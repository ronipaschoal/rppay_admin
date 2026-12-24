// Na web, um iframe com o app; fora dela (testes), um placeholder.
export 'app_frame_stub.dart' if (dart.library.js_interop) 'app_frame_web.dart';
