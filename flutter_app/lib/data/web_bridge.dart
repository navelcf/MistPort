import 'dart:convert';
import 'dart:js_interop';

const localBridgeBase = 'http://127.0.0.1:8765';

@JS('fetch')
external JSPromise<_JsResponse> _jsFetch(JSString url, _JsFetchInit init);

extension type _JsFetchInit._(JSObject _) implements JSObject {
  external factory _JsFetchInit({
    String method,
    JSAny? headers,
    String body,
  });
}

extension type _JsResponse._(JSObject _) implements JSObject {
  external int get status;
  external JSPromise<JSString> text();
}

Future<Map<String, dynamic>> postLocalBridge(
  String path,
  Map<String, dynamic> payload,
) async {
  try {
    final resp = await _jsFetch(
      '$localBridgeBase$path'.toJS,
      _JsFetchInit(
        method: 'POST',
        headers: {'Content-Type': 'application/json'}.jsify(),
        body: jsonEncode(payload),
      ),
    ).toDart;
    final text = (await resp.text().toDart).toDart;
    return jsonDecode(text) as Map<String, dynamic>;
  } catch (e) {
    throw StateError(
      '无法连接本地桥接服务 ($localBridgeBase)。\n'
      '在 Chrome 预览模式下，请另开一个终端运行：\n'
      'py e:\\cf-proxy\\app.py --no-browser\n'
      '（打包为 Android APK 安装后无需 Python，将原生直连 Cloudflare）',
    );
  }
}
