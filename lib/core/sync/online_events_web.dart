import 'dart:async';
import 'dart:js_interop';

@JS('window.addEventListener')
external void _listen(JSString type, JSFunction callback);

@JS('window.removeEventListener')
external void _remove(JSString type, JSFunction callback);

Stream<void> onlineEvents() => Stream.multi((events) {
  final callback = ((JSAny? _) => events.add(null)).toJS;
  _listen('online'.toJS, callback);
  events.onCancel = () => _remove('online'.toJS, callback);
});
