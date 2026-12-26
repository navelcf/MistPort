// Minimal transparent Cloudflare Worker WebSocket-to-TCP relay script
// Pure native WebSocket + cloudflare:sockets, no obfuscation, no external telemetry

import { connect } from 'cloudflare:sockets';

const WS_OPEN = 1;
const WS_CLOSING = 2;

export default {
  async fetch(request, env) {
    try {
      const upgradeHeader = request.headers.get('Upgrade');
      if (!upgradeHeader || upgradeHeader.toLowerCase() !== 'websocket') {
        return new Response('OK', {
          status: 200,
          headers: { 'content-type': 'text/plain; charset=utf-8' },
        });
      }

      const tokenId = (env.UUID || '').trim().toLowerCase();
      const relayHost = (env.PROXYIP || '').trim();
      if (!tokenId) {
        return new Response('Missing config', { status: 500 });
      }

      return await handleSocketUpgrade(request, tokenId, relayHost);
    } catch (err) {
      return new Response(`Runtime error: ${err && err.message ? err.message : String(err)}`, {
        status: 500,
      });
    }
  },
};

async function handleSocketUpgrade(request, tokenId, relayHost) {
  const pair = new WebSocketPair();
  const [client, server] = Object.values(pair);
  server.accept();

  const earlyHeader = request.headers.get('sec-websocket-protocol') || '';
  const readableWS = createWebSocketReadable(server, earlyHeader);

  const remoteHolder = { socket: null };
  let dnsWriter = null;
  let isDnsMode = false;

  readableWS
    .pipeTo(
      new WritableStream({
        async write(chunk) {
          if (isDnsMode && dnsWriter) {
            return dnsWriter(chunk);
          }
          if (remoteHolder.socket) {
            const writer = remoteHolder.socket.writable.getWriter();
            await writer.write(toUint8Array(chunk));
            writer.releaseLock();
            return;
          }

          const parsed = parsePacketHeader(chunk, tokenId);
          if (parsed.hasError) {
            throw new Error(parsed.message);
          }

          const ackHeader = new Uint8Array([parsed.version, 0]);
          const initialPayload = new Uint8Array(chunk.slice(parsed.payloadOffset));

          if (parsed.isUDP) {
            if (parsed.port === 53) {
              isDnsMode = true;
              const { write } = await createDnsRelay(server, ackHeader);
              dnsWriter = write;
              await dnsWriter(initialPayload.buffer);
              return;
            }
            throw new Error('Only DNS UDP/53 is supported');
          }

          await openTcpRelay(
            remoteHolder,
            parsed.host,
            parsed.port,
            initialPayload,
            server,
            ackHeader,
            relayHost
          );
        },
        close() {},
        abort() {},
      })
    )
    .catch(() => {
      safeClose(server);
    });

  return new Response(null, { status: 101, webSocket: client });
}

async function openTcpRelay(
  remoteHolder,
  targetHost,
  targetPort,
  initialPayload,
  serverSocket,
  ackHeader,
  relayHost
) {
  const relayList = relayHost
    ? relayHost
        .split(/[\s,;]+/)
        .map((s) => s.trim())
        .filter(Boolean)
    : [];

  async function connectAndSend(hostname, port) {
    const tcpSocket = connect({ hostname, port });
    remoteHolder.socket = tcpSocket;
    const writer = tcpSocket.writable.getWriter();
    if (initialPayload.byteLength > 0) {
      await writer.write(initialPayload);
    }
    writer.releaseLock();
    return tcpSocket;
  }

  async function retryAt(index) {
    if (index >= relayList.length) {
      safeClose(serverSocket);
      return;
    }
    const nextRetry = index + 1 < relayList.length ? () => retryAt(index + 1) : null;
    try {
      const { host, port } = parseHostPort(relayList[index], targetPort);
      const tcpSocket = await connectAndSend(host, port);
      if (!nextRetry) {
        tcpSocket.closed.catch(() => {}).finally(() => safeClose(serverSocket));
      }
      // 注意：绝不能 await pumpRemoteToWs，否则会阻塞 WritableStream 导致后续 TLS 握手包无法转发！
      pumpRemoteToWs(tcpSocket, serverSocket, ackHeader, nextRetry);
    } catch {
      if (nextRetry) {
        retryAt(index + 1);
      } else {
        safeClose(serverSocket);
      }
    }
  }

  const firstRetry = relayList.length > 0 ? () => retryAt(0) : null;
  try {
    const tcpSocket = await connectAndSend(targetHost, targetPort);
    pumpRemoteToWs(tcpSocket, serverSocket, ackHeader, firstRetry);
  } catch {
    if (firstRetry) {
      await firstRetry();
    } else {
      safeClose(serverSocket);
    }
  }
}

async function pumpRemoteToWs(remoteSocket, serverSocket, ackHeader, retry) {
  let header = ackHeader;
  let receivedAny = false;

  await remoteSocket.readable
    .pipeTo(
      new WritableStream({
        async write(chunk) {
          receivedAny = true;
          if (serverSocket.readyState !== WS_OPEN) {
            throw new Error('Socket closed');
          }
          const bytes = toUint8Array(chunk);
          if (header) {
            const merged = new Uint8Array(header.byteLength + bytes.byteLength);
            merged.set(header, 0);
            merged.set(bytes, header.byteLength);
            serverSocket.send(merged.buffer);
            header = null;
          } else {
            serverSocket.send(bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength));
          }
        },
      })
    )
    .catch(() => {
      if (!retry) {
        safeClose(serverSocket);
      }
    });

  if (!receivedAny && retry) {
    await retry();
    return;
  }
  if (!receivedAny) {
    safeClose(serverSocket);
  }
}

function createWebSocketReadable(ws, earlyHeader) {
  let cancelled = false;
  return new ReadableStream({
    start(controller) {
      ws.addEventListener('message', (event) => {
        if (!cancelled) {
          controller.enqueue(event.data);
        }
      });
      ws.addEventListener('close', () => {
        safeClose(ws);
        if (!cancelled) controller.close();
      });
      ws.addEventListener('error', (err) => {
        controller.error(err);
      });

      const { earlyData, error } = decodeEarlyBase64(earlyHeader);
      if (error) {
        controller.error(error);
      } else if (earlyData) {
        controller.enqueue(earlyData);
      }
    },
    cancel() {
      cancelled = true;
      safeClose(ws);
    },
  });
}

function parsePacketHeader(buf, expectedId) {
  if (buf.byteLength < 24) {
    return { hasError: true, message: 'Packet too short' };
  }

  const version = new Uint8Array(buf.slice(0, 1))[0];
  const clientId = formatId(new Uint8Array(buf.slice(1, 17)));
  if (clientId !== expectedId) {
    return { hasError: true, message: 'Unauthorized ID' };
  }

  const optLen = new Uint8Array(buf.slice(17, 18))[0];
  const cmd = new Uint8Array(buf.slice(18 + optLen, 19 + optLen))[0];
  if (cmd !== 1 && cmd !== 2) {
    return { hasError: true, message: `Unsupported command ${cmd}` };
  }

  const portOffset = 19 + optLen;
  const port = new DataView(buf.slice(portOffset, portOffset + 2)).getUint16(0);

  const addrTypeOffset = portOffset + 2;
  const addrType = new Uint8Array(buf.slice(addrTypeOffset, addrTypeOffset + 1))[0];
  let addrStart = addrTypeOffset + 1;
  let addrLen = 0;
  let host = '';

  if (addrType === 1) {
    addrLen = 4;
    host = new Uint8Array(buf.slice(addrStart, addrStart + addrLen)).join('.');
  } else if (addrType === 2) {
    addrLen = new Uint8Array(buf.slice(addrStart, addrStart + 1))[0];
    addrStart += 1;
    host = new TextDecoder().decode(buf.slice(addrStart, addrStart + addrLen));
  } else if (addrType === 3) {
    addrLen = 16;
    const view = new DataView(buf.slice(addrStart, addrStart + addrLen));
    const parts = [];
    for (let i = 0; i < 8; i++) {
      parts.push(view.getUint16(i * 2).toString(16));
    }
    host = `[${parts.join(':')}]`;
  } else {
    return { hasError: true, message: `Invalid address type ${addrType}` };
  }

  if (!host) {
    return { hasError: true, message: 'Empty host' };
  }

  return {
    hasError: false,
    host,
    port,
    payloadOffset: addrStart + addrLen,
    version,
    isUDP: cmd === 2,
  };
}

async function createDnsRelay(ws, ackHeader) {
  let ackSent = false;
  const transform = new TransformStream({
    transform(chunk, controller) {
      for (let i = 0; i < chunk.byteLength; ) {
        const len = new DataView(chunk.slice(i, i + 2)).getUint16(0);
        const packet = new Uint8Array(chunk.slice(i + 2, i + 2 + len));
        i += 2 + len;
        controller.enqueue(packet);
      }
    },
  });

  transform.readable
    .pipeTo(
      new WritableStream({
        async write(dnsPacket) {
          const resp = await fetch('https://1.1.1.1/dns-query', {
            method: 'POST',
            headers: { 'content-type': 'application/dns-message' },
            body: dnsPacket,
          });
          const result = await resp.arrayBuffer();
          const size = result.byteLength;
          const sizeBuf = new Uint8Array([(size >> 8) & 0xff, size & 0xff]);
          if (ws.readyState !== WS_OPEN) return;

          const out = new Uint8Array(
            (ackSent ? 0 : ackHeader.byteLength) + sizeBuf.byteLength + size
          );
          let pos = 0;
          if (!ackSent) {
            out.set(ackHeader, pos);
            pos += ackHeader.byteLength;
            ackSent = true;
          }
          out.set(sizeBuf, pos);
          pos += sizeBuf.byteLength;
          out.set(new Uint8Array(result), pos);
          ws.send(out.buffer);
        },
      })
    )
    .catch(() => {});

  const writer = transform.writable.getWriter();
  return { write: (chunk) => writer.write(chunk) };
}

function parseHostPort(input, fallbackPort) {
  const s = input.trim();
  const idx = s.lastIndexOf(':');
  if (idx > 0 && !s.endsWith(']')) {
    const p = Number(s.slice(idx + 1));
    if (Number.isInteger(p) && p > 0 && p <= 65535) {
      return { host: s.slice(0, idx), port: p };
    }
  }
  return { host: s, port: fallbackPort || 443 };
}

function decodeEarlyBase64(str) {
  if (!str) return { earlyData: null, error: null };
  try {
    const normalized = str.replace(/-/g, '+').replace(/_/g, '/');
    const decoded = atob(normalized);
    const bytes = new Uint8Array(decoded.length);
    for (let i = 0; i < decoded.length; i++) {
      bytes[i] = decoded.charCodeAt(i);
    }
    return { earlyData: bytes.buffer, error: null };
  } catch (error) {
    return { earlyData: null, error };
  }
}

function toUint8Array(data) {
  if (data instanceof Uint8Array) return data;
  if (ArrayBuffer.isView(data)) {
    return new Uint8Array(data.buffer, data.byteOffset, data.byteLength);
  }
  return new Uint8Array(data);
}

function formatId(arr) {
  const hex = Array.from(arr, (b) => b.toString(16).padStart(2, '0')).join('');
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

function safeClose(ws) {
  try {
    if (ws.readyState === WS_OPEN || ws.readyState === WS_CLOSING) {
      ws.close();
    }
  } catch (_) {}
}
