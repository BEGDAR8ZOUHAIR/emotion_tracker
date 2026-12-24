import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(
      BlocProvider(
        create: (_) => EmotionBloc(),
        child: const EmotionApp(),
      ),
    );

// ---------- BLOC ----------
sealed class EmotionEvent extends Equatable {
  const EmotionEvent();
  @override
  List<Object?> get props => [];
}

class EmotionChanged extends EmotionEvent {
  final int index;
  const EmotionChanged(this.index);
  @override
  List<Object?> get props => [index];
}

class EmotionSaved extends EmotionEvent {
  final String note;
  const EmotionSaved(this.note);
  @override
  List<Object?> get props => [note];
}

class EmotionState extends Equatable {
  final int index;
  final bool saved;
  const EmotionState({this.index = 4, this.saved = false});

  EmotionState copyWith({int? index, bool? saved}) =>
      EmotionState(index: index ?? this.index, saved: saved ?? this.saved);

  @override
  List<Object?> get props => [index, saved];
}

class EmotionBloc extends Bloc<EmotionEvent, EmotionState> {
  EmotionBloc() : super(const EmotionState()) {
    on<EmotionChanged>((event, emit) {
      emit(state.copyWith(index: event.index, saved: false));
    });
    on<EmotionSaved>((event, emit) async {
      await EntryStorage.add(
        EmotionEntry(state.index, event.note, DateTime.now()),
      );
      emit(state.copyWith(saved: true));
    });
  }
}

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

class EmotionEntry {
  final int emotionIndex;
  final String note;
  final DateTime date;
  EmotionEntry(this.emotionIndex, this.note, this.date);

  Map<String, dynamic> toJson() => {
        'emotionIndex': emotionIndex,
        'note': note,
        'date': date.toIso8601String(),
      };

  factory EmotionEntry.fromJson(Map<String, dynamic> json) => EmotionEntry(
        json['emotionIndex'] as int,
        json['note'] as String? ?? '',
        DateTime.parse(json['date'] as String),
      );
}

class EntryStorage {
  static const _key = 'emotion_entries';

  static Future<List<EmotionEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    return raw
        .map((e) => EmotionEntry.fromJson(jsonDecode(e)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  static Future<void> add(EmotionEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    raw.add(jsonEncode(entry.toJson()));
    await prefs.setStringList(_key, raw);
  }

  static Future<void> delete(EmotionEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = await load();
    entries.removeWhere(
      (e) => e.date == entry.date && e.emotionIndex == entry.emotionIndex,
    );
    await prefs.setStringList(
      _key,
      entries.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }
}

class EmotionHome extends StatefulWidget {
  const EmotionHome({super.key});
  @override
  State<EmotionHome> createState() => _EmotionHomeState();
}

class _EmotionHomeState extends State<EmotionHome> {
  final _controller = PageController(initialPage: 4);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EmotionBloc, EmotionState>(
      builder: (context, state) {
        final emotion = emotions[state.index];
        return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
        color: emotion.background,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: WavePainter(emotion.accent),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.bar_chart),
                          color: const Color(0xFF3E2723),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const StatsScreen(),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.history),
                          color: const Color(0xFF3E2723),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HistoryScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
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
                      onPageChanged: (i) => context.read<EmotionBloc>().add(EmotionChanged(i)),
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
                        width: i == state.index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == state.index
                              ? Colors.black87
                              : Colors.black26,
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
                            context
                                .read<EmotionBloc>()
                                .add(EmotionSaved(note));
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
      },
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
        size.width * 0.55, size.height * 0.35,
        size.width * 1.05, size.height * 0.55,
        size.width * 0.82, size.height,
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
      center + Offset(-radius * 0.35, -radius * 0.2), 9, eyePaint);
    canvas.drawCircle(
      center + Offset(radius * 0.35, -radius * 0.2), 9, eyePaint);

    final cheekPaint = Paint()
      ..color = Colors.pinkAccent.withValues(alpha: 0.45);
    canvas.drawCircle(
      center + Offset(-radius * 0.55, radius * 0.15), 14, cheekPaint);
    canvas.drawCircle(
      center + Offset(radius * 0.55, radius * 0.15), 14, cheekPaint);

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
                    labelStyle: const TextStyle(color: Colors.black87),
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

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<EmotionEntry>> _entries = EntryStorage.load();

  String _formatDate(DateTime d) =>
      '${d.day}/${d.month}/${d.year}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: FutureBuilder<List<EmotionEntry>>(
        future: _entries,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data!;
          if (entries.isEmpty) {
            return const Center(
              child: Text('No emotions saved yet.\nSelect your first one!'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            itemBuilder: (context, i) {
              final entry = entries[i];
              final emotion = emotions[entry.emotionIndex];
              return Card(
                color: emotion.background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: emotion.accent),
                  title: Text(
                    emotion.label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      _formatDate(entry.date),
                      if (entry.note.isNotEmpty) entry.note,
                    ].join('\n'),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await EntryStorage.delete(entry);
                      setState(() => _entries = EntryStorage.load());
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your week')),
      body: FutureBuilder<List<EmotionEntry>>(
        future: EntryStorage.load(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data!;
          final counts = List<int>.filled(emotions.length, 0);
          for (final e in entries) {
            counts[e.emotionIndex]++;
          }
          final maxCount = counts.fold(1, (a, b) => a > b ? a : b);
          final days = entries
              .map((e) => DateTime(e.date.year, e.date.month, e.date.day))
              .toSet()
              .length;

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entries.length} check-ins • $days active days',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 32),
                for (var i = 0; i < emotions.length; i++) ...[
                  Row(
                    children: [
                      SizedBox(width: 86, child: Text(emotions[i].label)),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: counts[i] / maxCount,
                          minHeight: 18,
                          borderRadius: BorderRadius.circular(99),
                          backgroundColor: Colors.black12,
                          color: emotions[i].accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('${counts[i]}'),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
