import 'package:flutter/material.dart';

void main() => runApp(const EmotionApp());

class EmotionApp extends StatelessWidget {
  const EmotionApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: EmotionHome(),
    );
  }
}

class Emotion {
  final String label;
  final Color background;
  final Color accent;
  final double mouthCurve; // -1 sad .. 1 happy
  const Emotion(this.label, this.background, this.accent, this.mouthCurve);
}

const emotions = <Emotion>[
  Emotion('Very bad', Color(0xFFB388FF), Color(0xFF7C4DFF), -1),
  Emotion('Bad', Color(0xFF82B1FF), Color(0xFF448AFF), -0.5),
  Emotion('Okay', Color(0xFF80CBC4), Color(0xFF26A69A), 0),
  Emotion('Good', Color(0xFFA5D6A7), Color(0xFF66BB6A), 0.5),
  Emotion('Very good!', Color(0xFFFF8FAB), Color(0xFFFFD93D), 1),
];

class EmotionHome extends StatefulWidget {
  const EmotionHome({super.key});
  @override
  State<EmotionHome> createState() => _EmotionHomeState();
}

class _EmotionHomeState extends State<EmotionHome> {
  final _controller = PageController(initialPage: 4);
  int _index = 4;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emotion = emotions[_index];
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
        color: emotion.background,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: WavePainter(emotion.accent)),
            ),
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 48),
                  const Text(
                    'How are you\nfeeling today?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF3E2723),
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      emotion.label,
                      key: ValueKey(emotion.label),
                      style: const TextStyle(
                        fontSize: 20,
                        color: Color(0xFF5D4037),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: emotions.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (context, i) {
                        return Center(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: emotions[i].mouthCurve),
                            duration: const Duration(milliseconds: 450),
                            builder: (context, curve, _) {
                              return CustomPaint(
                                size: const Size(180, 180),
                                painter: FacePainter(
                                  color: emotions[i].accent,
                                  mouthCurve: curve,
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(emotions.length, (i) {
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _index ? Colors.black87 : Colors.black26,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () async {
                          final note = await Navigator.push<String>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NoteScreen(emotion: emotion),
                            ),
                          );
                          if (!context.mounted) return;
                          if (note != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Saved: ${emotion.label} — $note',
                                ),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        child: const Text(
                          'Select',
                          style: TextStyle(fontSize: 17),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WavePainter extends CustomPainter {
  final Color color;
  WavePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.85);
    final path = Path()
      ..moveTo(size.width * 0.72, 0)
      ..cubicTo(
        size.width * 0.55,
        size.height * 0.35,
        size.width * 1.05,
        size.height * 0.55,
        size.width * 0.82,
        size.height,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(WavePainter old) => old.color != color;
}

class FacePainter extends CustomPainter {
  final Color color;
  final double mouthCurve;
  FacePainter({required this.color, required this.mouthCurve});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    canvas.drawCircle(center, radius, Paint()..color = color);

    final eyePaint = Paint()..color = const Color(0xFF3E2723);
    canvas.drawCircle(
      center + Offset(-radius * 0.35, -radius * 0.2),
      9,
      eyePaint,
    );
    canvas.drawCircle(
      center + Offset(radius * 0.35, -radius * 0.2),
      9,
      eyePaint,
    );

    final cheekPaint = Paint()
      ..color = Colors.pinkAccent.withValues(alpha: 0.45);
    canvas.drawCircle(
      center + Offset(-radius * 0.55, radius * 0.15),
      14,
      cheekPaint,
    );
    canvas.drawCircle(
      center + Offset(radius * 0.55, radius * 0.15),
      14,
      cheekPaint,
    );

    final mouthPaint = Paint()
      ..color = const Color(0xFF3E2723)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    final mouthRect = Rect.fromCenter(
      center: center + Offset(0, radius * (mouthCurve >= 0 ? 0.12 : 0.48)),
      width: radius * 0.85,
      height: radius * (0.2 + mouthCurve.abs() * 0.45),
    );

    if (mouthCurve >= 0) {
      canvas.drawArc(mouthRect, 0.15, 2.84, false, mouthPaint);
    } else {
      canvas.drawArc(mouthRect, 3.29, 2.84, false, mouthPaint);
    }
  }

  @override
  bool shouldRepaint(FacePainter old) =>
      old.color != color || old.mouthCurve != mouthCurve;
}

class NoteScreen extends StatefulWidget {
  final Emotion emotion;
  const NoteScreen({super.key, required this.emotion});

  @override
  State<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends State<NoteScreen> {
  final _noteController = TextEditingController();
  final _tags = ['Work', 'Family', 'Health', 'Study', 'Friends', 'Money'];
  final _selectedTags = <String>{};

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emotion = widget.emotion;
    return Scaffold(
      backgroundColor: emotion.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF3E2723),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'You feel: ${emotion.label}',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF3E2723),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Why do you feel this way?',
                style: TextStyle(fontSize: 17, color: Color(0xFF5D4037)),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _tags.map((tag) {
                  final selected = _selectedTags.contains(tag);
                  return FilterChip(
                    label: Text(tag),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        value
                            ? _selectedTags.add(tag)
                            : _selectedTags.remove(tag);
                      });
                    },
                    selectedColor: emotion.accent,
                    backgroundColor: Colors.white.withValues(alpha: 0.55),
                    checkmarkColor: Colors.black87,
                    labelStyle: const TextStyle(color: Colors.white),
                    side: BorderSide.none,
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _noteController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Write a short note...',
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.65),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    final tags = _selectedTags.join(', ');
                    final note = _noteController.text.trim();
                    Navigator.pop(
                      context,
                      [tags, note].where((e) => e.isNotEmpty).join(' • '),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  child: const Text('Save', style: TextStyle(fontSize: 17)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
