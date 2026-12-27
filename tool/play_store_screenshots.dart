/// Draws the Play Store screenshots, using the real pages of the app, and the
/// feature graphic and the header of the developer page:
///
///     flutter test tool/play_store_screenshots.dart
///
/// Google Play wants them without transparency, so convert them afterwards:
///
///     mogrify -alpha off -define png:color-type=2 public/play-store/*.png public/feature-graphic.png public/developer-header.png
///
/// The frames are cut from one wide strip, so that things can reach from one
/// into the next.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/models/habit_shape.dart';
import 'package:norm/src/pages/habit_details_page.dart';
import 'package:norm/src/pages/home_page.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/providers/settings_provider.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/utils/extensions.dart';
import 'package:norm/src/widgets/add_reminder_sheet.dart';
import 'package:norm/src/widgets/color_picker_row.dart';
import 'package:norm/src/widgets/habit_day_row.dart';
import 'package:norm/src/widgets/habit_row.dart';
import 'package:norm/src/widgets/shape_picker.dart';
import 'package:norm/src/widgets/streaks_card.dart';
import 'package:provider/provider.dart';

const _frame = Size(1080, 1920);
const _ink = Color(0xFF14181B);

/// Taken from the real widget, as Flutter can't draw that one.
final _widget = FileImage(
  File('android/app/src/main/res/drawable-nodpi/widget_preview.png'),
);
final _icon = FileImage(File('public/icon.png'));

const _blue = Color(0xFFA7E3FB);
const _lavender = Color(0xFFCDBDFF);
const _pink = Color(0xFFFFB8D9);
const _coral = Color(0xFFFF8B6B);
const _peach = Color(0xFFFFD0A1);
const _yellow = Color(0xFFFBE796);
const _green = Color(0xFFBCE8A4);
const _mint = Color(0xFFA3EBD0);
const _lime = Color(0xFFB2E348);

final _habits = <HabitModel>[
  _habit('Running', 0, HabitShape.cookie, '1010101', weekly: 3),
  _habit('Read 20 pages', 1, HabitShape.clover, '1111111', streak: 48),
  _habit('Gym', 3, HabitShape.sunny, '0101011', weekly: 3),
  _habit('Drink water', 7, HabitShape.circle, '1101111'),
  _habit('Meditate', 4, HabitShape.diamond, '0111111'),
  _habit('Journal', 2, HabitShape.heart, '1011110'),
  _habit('Stretch', 6, HabitShape.flower, '1110111'),
];

/// [week] has the last seven days, up to today.
HabitModel _habit(
  String name,
  int color,
  HabitShape shape,
  String week, {
  int weekly = 0,
  int streak = 0,
}) {
  final random = Random(name.length * 7 + color);
  final today = DateTime.now();
  var habit = HabitModel(
    id: name,
    name: name,
    color: AppColors.habitColors[color].color,
    shape: shape,
    order: 0,
    interval: weekly > 0 ? HabitInterval.weekly : HabitInterval.daily,
    targetFrequency: max(weekly, 1),
  );
  for (var day = 0; day < 200; day++) {
    final date = today.addDays(-day);
    final done = day < 7
        ? week[6 - day] == '1'
        : day < streak ||
              (day != streak &&
                  (weekly > 0
                      ? date.weekday.isOdd && random.nextDouble() < 0.95
                      : random.nextDouble() < 0.82));
    if (done) habit = habit.withCompletion(date, completed: true);
  }
  return habit;
}

HabitModel _named(String name) => _habits.firstWhere((h) => h.name == name);

class _Settings extends ChangeNotifier implements SettingsProvider {
  _Settings(this.homeView);

  @override
  final HomeView homeView;

  @override
  ThemeMode get themeMode => ThemeMode.light;

  @override
  Future<void> setHomeView(HomeView view) async {}

  @override
  Future<void> setThemeMode(ThemeMode mode) async {}

  @override
  bool get haptics => true;

  @override
  Future<void> setHaptics(bool enabled) async {}
}

/// A phone showing [child], which is laid out as on a real one.
class _Phone extends StatelessWidget {
  const _Phone({
    required this.child,
    this.width = 800,
    this.view = HomeView.week,
    this.brightness = Brightness.light,
  });

  static const screen = Size(412, 880);

  final Widget child;
  final double width;
  final HomeView view;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final isDark = brightness == Brightness.dark;
    final onScreen = isDark ? Colors.white : _ink;
    return SizedBox(
      width: width,
      child: FittedBox(
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2B3135) : _ink,
            borderRadius: BorderRadius.circular(55),
            boxShadow: const [
              BoxShadow(
                color: Color(0x38000000),
                blurRadius: 40,
                offset: Offset(0, 18),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(46),
            child: SizedBox.fromSize(
              size: screen,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: screen,
                  padding: EdgeInsets.only(top: 44, bottom: 20),
                ),
                child: ChangeNotifierProvider<SettingsProvider>.value(
                  value: _Settings(view),
                  child: Theme(
                    data: isDark ? AppTheme.dark : AppTheme.light,
                    child: Stack(
                      children: [
                        Positioned.fill(child: child),
                        Positioned(
                          top: 14,
                          left: 28,
                          right: 24,
                          child: Row(
                            spacing: 5,
                            children: [
                              Text(
                                '9:41',
                                style: TextStyle(
                                  fontFamily: 'Figtree',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: onScreen,
                                ),
                              ),
                              const Spacer(),
                              for (final icon in [
                                Symbols.signal_cellular_4_bar_rounded,
                                Symbols.wifi_rounded,
                                Symbols.battery_full_rounded,
                              ])
                                Icon(icon, size: 17, fill: 1, color: onScreen),
                            ],
                          ),
                        ),
                        Positioned(
                          top: 12,
                          left: screen.width / 2 - 11,
                          child: const CircleAvatar(
                            radius: 11,
                            backgroundColor: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Part of the app, enlarged on top of a phone.
class _PopOut extends StatelessWidget {
  const _PopOut({
    required this.width,
    required this.child,
    this.turn = 0,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
  });

  final double width;

  /// Of [child], before it is enlarged to [width].
  static const double layoutWidth = 388;
  final double turn;
  final double radius;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: turn,
      child: SizedBox(
        width: width,
        child: FittedBox(
          child: Container(
            width: layoutWidth,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(radius),
              clipBehavior: Clip.antiAlias,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Mood { happy, excited, wink, sleepy, wow }

/// One of the shapes of the logo, come to life.
class _Buddy extends StatelessWidget {
  const _Buddy(
    this.shape,
    this.color,
    this.size, {
    this.mood = _Mood.happy,
    this.turn = 0,
    this.look = Offset.zero,
    this.leftArm,
    this.rightArm,
    this.hasLegs = false,
  });

  final RoundedPolygon shape;
  final Color color;
  final double size;
  final _Mood mood;
  final double turn;

  /// Where the eyes point, up to 1 in each direction.
  final Offset look;

  /// Directions of the arms in degrees, with 0 to the side and 90 up.
  final double? leftArm;
  final double? rightArm;
  final bool hasLegs;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: turn,
    child: CustomPaint(size: Size.square(size), painter: _BuddyPainter(this)),
  );
}

class _BuddyPainter extends CustomPainter {
  _BuddyPainter(this.buddy);

  final _Buddy buddy;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.translate(s / 2, s / 2);
    final limb = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final (side, angle) in [(-1, buddy.leftArm), (1, buddy.rightArm)]) {
      if (angle == null) continue;
      final radians = angle * pi / 180;
      final start = Offset(side * s * 0.4, s * 0.08);
      final end =
          start +
          Offset(side * cos(radians) * s * 0.32, -sin(radians) * s * 0.32);
      final bend =
          Offset.lerp(start, end, 0.5)! + Offset(side * s * 0.07, s * 0.07);
      canvas.drawPath(
        Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(bend.dx, bend.dy, end.dx, end.dy),
        limb,
      );
    }
    if (buddy.hasLegs) {
      for (final side in [-1, 1]) {
        canvas.drawPath(
          Path()
            ..moveTo(side * s * 0.13, s * 0.38)
            ..lineTo(side * s * 0.14, s * 0.62)
            ..lineTo(side * s * 0.22, s * 0.62),
          limb,
        );
      }
    }

    canvas.drawPath(
      MaterialShapeBorder(shape: buddy.shape).getOuterPath(
        Rect.fromCenter(center: Offset.zero, width: s, height: s),
      ),
      Paint()..color = buddy.color,
    );
    _paintFace(canvas, s);
  }

  void _paintFace(Canvas canvas, double s) {
    final fill = Paint()..color = _ink;
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.032
      ..strokeCap = StrokeCap.round;
    canvas.translate(buddy.look.dx * s * 0.05, buddy.look.dy * s * 0.05);

    for (final side in [-1, 1]) {
      final eye = Offset(side * s * 0.13, -s * 0.05);
      final isClosed =
          buddy.mood == _Mood.sleepy || (buddy.mood == _Mood.wink && side == 1);
      if (isClosed) {
        canvas.drawArc(
          Rect.fromCenter(center: eye, width: s * 0.11, height: s * 0.07),
          buddy.mood == _Mood.sleepy ? 0 : pi,
          pi,
          false,
          line,
        );
      } else {
        canvas.drawOval(
          Rect.fromCenter(center: eye, width: s * 0.088, height: s * 0.125),
          fill,
        );
        canvas.drawCircle(
          eye + Offset(s * 0.014 + buddy.look.dx * s * 0.01, -s * 0.028),
          s * 0.017,
          Paint()..color = Colors.white,
        );
      }
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(side * s * 0.225, s * 0.055),
          width: s * 0.09,
          height: s * 0.05,
        ),
        Paint()..color = const Color(0x40F0484F),
      );
    }

    switch (buddy.mood) {
      case _Mood.excited:
        final mouth = Path()
          ..moveTo(-s * 0.085, s * 0.055)
          ..lineTo(s * 0.085, s * 0.055)
          ..arcToPoint(
            Offset(-s * 0.085, s * 0.055),
            radius: Radius.circular(s * 0.085),
          )
          ..close();
        canvas.drawPath(mouth, fill);
        canvas.save();
        canvas.clipPath(mouth);
        canvas.drawCircle(
          Offset(0, s * 0.15),
          s * 0.055,
          Paint()..color = const Color(0xFFFF7A7A),
        );
        canvas.restore();
      case _Mood.wow:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, s * 0.095),
            width: s * 0.06,
            height: s * 0.08,
          ),
          fill,
        );
      case _Mood.sleepy || _Mood.happy || _Mood.wink:
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(0, s * 0.05),
            width: s * 0.13,
            height: s * 0.1,
          ),
          0.15,
          pi - 0.3,
          false,
          line,
        );
    }
  }

  @override
  bool shouldRepaint(_BuddyPainter old) => true;
}

class _Headline extends StatelessWidget {
  const _Headline(
    this.text, {
    this.size = 134,
    this.color = _ink,
  });

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontFamily: 'Figtree',
      fontWeight: FontWeight.w900,
      fontSize: size,
      height: 1,
      letterSpacing: -size * 0.035,
      color: color,
    ),
  );
}

Widget _shape(RoundedPolygon shape, Color color, double size) => Container(
  width: size,
  height: size,
  decoration: ShapeDecoration(
    color: color,
    shape: MaterialShapeBorder(shape: shape),
  ),
);

Widget _habitsPage({
  required HomeView view,
  Brightness brightness = Brightness.light,
  double width = 800,
}) => _Phone(
  view: view,
  brightness: brightness,
  width: width,
  child: const HomePage(),
);

/// A phone's home screen, with made-up apps.
class _HomeScreen extends StatelessWidget {
  const _HomeScreen();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1C5A78), Color(0xFF3A3470)],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(28, 530, 28, 0),
      child: Wrap(
        spacing: 38,
        runSpacing: 30,
        children: [
          for (final (icon, color) in [
            (Symbols.call_rounded, _green),
            (Symbols.chat_bubble_rounded, _blue),
            (Symbols.photo_camera_rounded, _pink),
            (Symbols.music_note_rounded, _coral),
            (Symbols.map_rounded, _yellow),
            (Symbols.calendar_month_rounded, _lavender),
            (Symbols.mail_rounded, _peach),
            (Symbols.settings_rounded, Colors.white),
          ])
            CircleAvatar(
              radius: 30,
              backgroundColor: color,
              child: Icon(icon, size: 30, fill: 1, color: _ink),
            ),
        ],
      ),
    ),
  );
}

/// What is on each frame, at positions relative to it.
final _frames = <(Color, List<Widget>)>[
  (
    Colors.black,
    [
      const Positioned(
        left: 0,
        right: 0,
        top: 120,
        child: _Headline('A simple\nhabit tracker', size: 158, color: _blue),
      ),
      Positioned(
        left: 140,
        top: 1080,
        child: _habitsPage(view: HomeView.week, brightness: Brightness.dark),
      ),
      Positioned(
        left: 90,
        top: 560,
        child: _Buddy(
          MaterialShapes.cookie9Sided,
          _blue,
          370,
          mood: _Mood.excited,
          turn: -0.08,
          look: const Offset(0.6, 0),
        ),
      ),
      Positioned(
        left: 420,
        top: 780,
        child: _Buddy(
          MaterialShapes.sunny,
          _lime,
          350,
          turn: 0.06,
          look: const Offset(0.6, 0.2),
        ),
      ),
      Positioned(
        left: 520,
        top: 560,
        child: _Buddy(
          MaterialShapes.circle,
          _lavender,
          150,
          mood: _Mood.wow,
          look: const Offset(0.8, 0),
        ),
      ),
    ],
  ),
  (
    _lavender,
    [
      // Peeks out of the first frame.
      Positioned(
        left: -290,
        top: 600,
        child: _Buddy(
          MaterialShapes.clover4Leaf,
          _coral,
          430,
          mood: _Mood.wink,
          turn: 0.1,
          look: const Offset(0.9, 0.2),
        ),
      ),
      const Positioned(
        left: 0,
        right: 0,
        top: 130,
        child: _Headline('Done in\none tap'),
      ),
      Positioned(
        left: 180,
        top: 520,
        child: _habitsPage(view: HomeView.day, width: 780),
      ),
      Positioned(
        left: 90,
        top: 890,
        child: _PopOut(
          width: 900,
          turn: -0.045,
          child: HabitDayRow(
            habit: _named('Read 20 pages'),
            onTap: () {},
            onToggle: (_) {},
          ),
        ),
      ),
    ],
  ),
  (
    _peach,
    [
      Positioned(
        left: 140,
        top: -240,
        child: _Phone(child: HabitDetailsPage(habit: _named('Read 20 pages'))),
      ),
      Positioned(
        left: 70,
        top: 110,
        child: _PopOut(
          width: 940,
          turn: 0.03,
          radius: 44,
          padding: const EdgeInsets.all(8),
          child: Theme(
            data: AppTheme.seeded(Brightness.light, _lavender),
            child: StreaksCard(habit: _named('Read 20 pages')),
          ),
        ),
      ),
      const Positioned(
        left: 0,
        right: 0,
        bottom: 130,
        child: _Headline('Keep your\nstreak alive'),
      ),
    ],
  ),
  (
    _green,
    [
      const Positioned(
        left: 0,
        right: 0,
        top: 130,
        child: _Headline('Watch it\nall add up'),
      ),
      Positioned(
        left: 110,
        top: 560,
        child: _habitsPage(view: HomeView.history, width: 860),
      ),
    ],
  ),
  (
    _mint,
    [
      const Positioned(
        left: 0,
        right: 0,
        top: 130,
        child: _Headline('Right on your\nhome screen', size: 130),
      ),
      const Positioned(
        left: 140,
        top: 520,
        child: _Phone(brightness: Brightness.dark, child: _HomeScreen()),
      ),
      Positioned(
        left: 50,
        top: 790,
        child: Transform.rotate(
          angle: -0.03,
          child: Container(
            width: 980,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 44,
                  offset: Offset(0, 26),
                ),
              ],
            ),
            child: Image(
              image: _widget,
              fit: BoxFit.fitWidth,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    ],
  ),
  (
    _pink,
    [
      const Positioned(
        left: 0,
        right: 0,
        top: 130,
        child: _Headline('Make every\nhabit yours'),
      ),
      Positioned(
        left: 90,
        top: 540,
        child: _PopOut(
          width: 900,
          turn: -0.03,
          child: HabitRow(
            habit: _named('Journal').copyWith(
              color: AppColors.habitColors.first.color,
            ),
          ),
        ),
      ),
      Positioned(
        left: 120,
        top: 880,
        child: _PopOut(
          width: 840,
          turn: 0.02,
          padding: const EdgeInsets.all(12),
          child: ColorPickerRow(
            onColorSelected: (_) {},
            selectedColor: AppColors.habitColors.first.color,
            shape: HabitShape.heart,
          ),
        ),
      ),
      Positioned(
        left: 120,
        top: 1300,
        child: _PopOut(
          width: 840,
          turn: -0.02,
          padding: const EdgeInsets.all(12),
          child: ShapePicker(
            onShapeSelected: (_) {},
            selectedShape: HabitShape.heart,
            color: AppColors.habitColors.first.color,
          ),
        ),
      ),
    ],
  ),
  (
    _yellow,
    [
      Positioned(
        left: 140,
        top: -420,
        child: _Phone(
          child: Builder(
            builder: (context) => ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Material(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: AddReminderSheet(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 70,
        top: 120,
        child: _PopOut(
          width: 940,
          turn: -0.03,
          padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
          child: Row(
            spacing: 14,
            children: [
              Image(
                image: _icon,
                width: 48,
                height: 48,
                frameBuilder: (_, child, _, _) => ClipOval(child: child),
              ),
              const Expanded(
                child: Text.rich(
                  TextSpan(
                    text: 'Norm Reminder: Meditate\n',
                    style: TextStyle(
                      fontFamily: 'Figtree',
                      fontSize: 18,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                    children: [
                      TextSpan(
                        text: 'Time to log your habit!',
                        style: TextStyle(fontWeight: FontWeight.w400),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const Positioned(
        left: 0,
        right: 0,
        bottom: 130,
        child: _Headline('A nudge when\nyou need it', size: 130),
      ),
    ],
  ),
  (
    _blue,
    [
      const Positioned(
        left: 0,
        right: 0,
        top: 190,
        child: _Headline('No ads.\nNo account.', size: 170),
      ),
      Positioned(
        left: 60,
        right: 60,
        top: 640,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 20,
          children: [
            for (final (icon, label) in [
              (Symbols.code_rounded, 'Open source'),
              (Symbols.cloud_off_rounded, 'Works offline'),
              (Symbols.download_rounded, 'Export your habits'),
            ])
              Container(
                padding: const EdgeInsets.fromLTRB(32, 22, 40, 22),
                decoration: const ShapeDecoration(
                  color: Colors.white,
                  shape: StadiumBorder(),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 16,
                  children: [
                    Icon(icon, size: 48, weight: 700, color: _ink),
                    Text(
                      label,
                      style: const TextStyle(
                        fontFamily: 'Figtree',
                        fontSize: 42,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      // All four habits of the logo are done.
      Positioned(
        left: 130,
        top: 1010,
        child: _Buddy(
          MaterialShapes.cookie9Sided,
          Colors.white,
          370,
          mood: _Mood.excited,
          turn: -0.08,
          leftArm: 60,
          rightArm: 50,
        ),
      ),
      Positioned(
        left: 590,
        top: 1000,
        child: _Buddy(
          MaterialShapes.clover4Leaf,
          _coral,
          370,
          mood: _Mood.wink,
          turn: 0.08,
          leftArm: 50,
          rightArm: 60,
        ),
      ),
      Positioned(
        left: 130,
        top: 1420,
        child: _Buddy(
          MaterialShapes.sunny,
          _lime,
          370,
          leftArm: -30,
          rightArm: 75,
          hasLegs: true,
        ),
      ),
      Positioned(
        left: 590,
        top: 1420,
        child: _Buddy(
          MaterialShapes.puffyDiamond,
          _lavender,
          370,
          mood: _Mood.excited,
          leftArm: 75,
          rightArm: 60,
          hasLegs: true,
        ),
      ),
    ],
  ),
];

/// Drawn last and in strip coordinates, over the edges between frames.
final _overlays = <Widget>[
  // From "Done in one tap" to "Keep your streak alive".
  Positioned(
    left: 1080 * 2 - 230,
    top: 1360,
    child: _Buddy(
      MaterialShapes.sunny,
      _lime,
      400,
      mood: _Mood.excited,
      turn: 0.1,
      look: const Offset(0.8, 0),
    ),
  ),
  // From "Keep your streak alive" to "Watch it all add up".
  Positioned(
    left: 1080 * 3 - 190,
    top: 1010,
    child: _Buddy(
      MaterialShapes.cookie9Sided,
      _blue,
      380,
      mood: _Mood.wow,
      turn: -0.08,
      look: const Offset(0.8, -0.3),
    ),
  ),
  // From "Watch it all add up" to "Right on your home screen".
  Positioned(
    left: 1080 * 4 - 110,
    top: 1480,
    child: _Buddy(
      MaterialShapes.heart,
      _coral,
      400,
      mood: _Mood.excited,
      turn: -0.08,
      look: const Offset(0.6, -0.4),
    ),
  ),
  // From "Make every habit yours" to "A nudge when you need it".
  Positioned(
    left: 1080 * 6 - 170,
    top: 1060,
    child: _Buddy(
      MaterialShapes.puffyDiamond,
      _lavender,
      400,
      mood: _Mood.sleepy,
      turn: 0.12,
    ),
  ),
  Positioned(
    left: 1080 * 6 + 250,
    top: 1275,
    child: Transform.rotate(
      angle: -0.15,
      child: const _Headline('zzz', size: 80),
    ),
  ),
  for (final (x, y, size, shape, color) in [
    (5500.0, 1690.0, 90.0, MaterialShapes.flower, Colors.white),
    (6040.0, 1740.0, 110.0, MaterialShapes.cookie9Sided, _yellow),
    (5820.0, 1640.0, 70.0, MaterialShapes.sunny, _green),
  ])
    Positioned(left: x, top: y, child: _shape(shape, color, size)),
];

/// The banner at the top of the store page. Its edges may be cut off, so the
/// words are in the middle.
final _featureGraphic = <Widget>[
  const Positioned(
    left: 0,
    right: 0,
    top: 74,
    child: _Headline('Small habits,\nevery day', size: 104),
  ),
  for (final (x, y, size, shape, color) in [
    (92.0, 78.0, 58.0, MaterialShapes.flower, _pink),
    (176.0, 196.0, 30.0, MaterialShapes.circle, Colors.white),
    (880.0, 70.0, 52.0, MaterialShapes.sunny, _yellow),
    (826.0, 190.0, 30.0, MaterialShapes.cookie9Sided, Colors.white),
  ])
    Positioned(left: x, top: y, child: _shape(shape, color, size)),
  Positioned(
    left: 60,
    top: 300,
    child: _Buddy(
      MaterialShapes.cookie9Sided,
      Colors.white,
      230,
      mood: _Mood.excited,
      turn: -0.08,
      look: const Offset(0.6, -0.5),
    ),
  ),
  Positioned(
    left: 290,
    top: 335,
    child: _Buddy(
      MaterialShapes.clover4Leaf,
      _coral,
      220,
      mood: _Mood.wink,
      turn: 0.08,
    ),
  ),
  Positioned(
    left: 515,
    top: 325,
    child: _Buddy(
      MaterialShapes.sunny,
      _lime,
      230,
      turn: -0.05,
      look: const Offset(0, -0.4),
    ),
  ),
  Positioned(
    left: 745,
    top: 300,
    child: _Buddy(
      MaterialShapes.puffyDiamond,
      _lavender,
      235,
      mood: _Mood.excited,
      turn: 0.1,
      look: const Offset(-0.6, -0.5),
    ),
  ),
];

/// The top of the developer page, which shows the name itself. It is cropped to
/// a wide strip, so the characters are in the middle.
final _developerHeader = <Widget>[
  for (final (x, y, size, shape, color) in [
    (150.0, 130.0, 130.0, MaterialShapes.flower, _pink),
    (520.0, 220.0, 60.0, MaterialShapes.circle, Colors.white),
    (860.0, 90.0, 100.0, MaterialShapes.cookie9Sided, _lavender),
    (1290.0, 210.0, 70.0, MaterialShapes.heart, _coral),
    (1520.0, 80.0, 120.0, MaterialShapes.sunny, _yellow),
    (1850.0, 230.0, 80.0, MaterialShapes.clover4Leaf, Colors.white),
    (100.0, 900.0, 80.0, MaterialShapes.sunny, _yellow),
    (420.0, 980.0, 120.0, MaterialShapes.clover4Leaf, _lavender),
    (800.0, 910.0, 60.0, MaterialShapes.flower, Colors.white),
    (1130.0, 1000.0, 100.0, MaterialShapes.circle, _pink),
    (1500.0, 900.0, 70.0, MaterialShapes.cookie9Sided, _lime),
    (1800.0, 960.0, 130.0, MaterialShapes.puffyDiamond, Colors.white),
  ])
    Positioned(left: x, top: y, child: _shape(shape, color, size)),
  for (final (index, (shape, color, mood, y, turn)) in [
    (MaterialShapes.cookie9Sided, Colors.white, _Mood.excited, 440.0, -0.08),
    (MaterialShapes.clover4Leaf, _coral, _Mood.wink, 470.0, 0.06),
    (MaterialShapes.sunny, _lime, _Mood.happy, 430.0, -0.04),
    (MaterialShapes.puffyDiamond, _lavender, _Mood.excited, 465.0, 0.05),
    (MaterialShapes.circle, _pink, _Mood.happy, 445.0, -0.05),
    (MaterialShapes.flower, _yellow, _Mood.wow, 460.0, 0.08),
  ].indexed)
    Positioned(
      left: 100 + index * 317,
      top: y,
      child: _Buddy(
        shape,
        color,
        264,
        mood: mood,
        turn: turn,
        look: Offset((2.5 - index) * 0.25, 0),
        hasLegs: true,
      ),
    ),
];

Future<void> _loadFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest) {
    final loader = FontLoader(family['family'] as String);
    for (final font in family['fonts'] as List) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _drawBanner(
  WidgetTester tester,
  String path,
  Size size,
  List<Widget> children, {
  double pixelRatio = 1,
}) async {
  await tester.runAsync(_loadFonts);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(
        key: key,
        child: Material(
          color: _blue,
          child: Stack(children: children),
        ),
      ),
    ),
  );
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('draws the Play Store screenshots', (tester) async {
    await tester.runAsync(_loadFonts);
    debugDisableShadows = false;
    final strip = Size(_frame.width * _frames.length, _frame.height);
    tester.view.physicalSize = strip;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Before anything shows them, as they'd never load on the test's clock.
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      for (final image in [_widget, _icon]) {
        await precacheImage(image, tester.element(find.byType(SizedBox)));
      }
    });

    final key = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => HabitsProvider({for (final h in _habits) h.id: h}),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: RepaintBoundary(
            key: key,
            child: Material(
              child: Stack(
                children: [
                  for (final (index, (color, _)) in _frames.indexed)
                    Positioned(
                      left: index * _frame.width,
                      width: _frame.width,
                      height: _frame.height,
                      child: ColoredBox(color: color),
                    ),
                  for (final (index, (_, children)) in _frames.indexed)
                    Positioned(
                      left: index * _frame.width,
                      width: _frame.width,
                      height: _frame.height,
                      child: Stack(clipBehavior: Clip.none, children: children),
                    ),
                  ..._overlays,
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // Not the time the script happens to run at.
    final sheet =
        tester.element(find.byType(AddReminderSheet)) as StatefulElement;
    // ignore: avoid_dynamic_calls
    (sheet.state as dynamic).selectedTime = const TimeOfDay(hour: 8, minute: 0);
    sheet.markNeedsBuild();

    // Not pumpAndSettle, as a blinking cursor never settles.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    final directory = Directory('public/play-store')
      ..createSync(recursive: true);
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // ignore: invalid_use_of_protected_member
    final layer = boundary.layer! as OffsetLayer;
    await tester.runAsync(() async {
      for (var index = 0; index < _frames.length; index++) {
        final image = await layer.toImage(
          Offset(index * _frame.width, 0) & _frame,
        );
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '${directory.path}/${index + 1}.png',
        ).writeAsBytesSync(png!.buffer.asUint8List());
      }
    });
    debugDisableShadows = true;
  }, timeout: const Timeout(Duration(minutes: 1)));

  testWidgets('draws the feature graphic', (tester) async {
    await _drawBanner(
      tester,
      'public/feature-graphic.png',
      const Size(1024, 500),
      _featureGraphic,
    );
  }, timeout: const Timeout(Duration(minutes: 1)));

  testWidgets('draws the developer page header', (tester) async {
    await _drawBanner(
      tester,
      'public/developer-header.png',
      const Size(2048, 1152),
      _developerHeader,
      pixelRatio: 2,
    );
  }, timeout: const Timeout(Duration(minutes: 1)));
}
