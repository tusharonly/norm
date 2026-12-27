import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// What the app feels like to touch: a vibration for each kind of action.
abstract final class Haptics {
  /// Whether the user wants the app to vibrate. [HapticsBinding] applies this.
  static bool enabled = true;

  /// Picking an option, or going back on something.
  static void select() => HapticFeedback.selectionClick();

  /// Pressing a button that stands out.
  static void tap() => HapticFeedback.lightImpact();

  /// Ticking off a day, or deleting something.
  static void click() => HapticFeedback.heavyImpact();

  /// Picking something up with a long press.
  static void lift() => HapticFeedback.vibrate();

  /// Finishing something. Needs Android 11, as does [error].
  static void success() => HapticFeedback.successNotification();

  static void error() => HapticFeedback.errorNotification();
}

/// Keeps the app from vibrating while [Haptics.enabled] is false. That includes
/// Flutter's own widgets, such as the time picker, which have no setting for it.
class HapticsBinding extends WidgetsFlutterBinding {
  @override
  BinaryMessenger createBinaryMessenger() =>
      HapticsFilter(super.createBinaryMessenger());
}

class HapticsFilter implements BinaryMessenger {
  const HapticsFilter(this._messenger);

  final BinaryMessenger _messenger;

  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    if (!Haptics.enabled && channel == SystemChannels.platform.name) {
      final codec = SystemChannels.platform.codec;
      if (codec.decodeMethodCall(message).method == 'HapticFeedback.vibrate') {
        return Future.value(codec.encodeSuccessEnvelope(null));
      }
    }
    return _messenger.send(channel, message);
  }

  @override
  void setMessageHandler(String channel, MessageHandler? handler) =>
      _messenger.setMessageHandler(channel, handler);

  @override
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    ui.PlatformMessageResponseCallback? callback,
  ) =>
      // The only way to pass this on, for as long as the interface has it.
      // ignore: deprecated_member_use
      _messenger.handlePlatformMessage(channel, data, callback);
}
