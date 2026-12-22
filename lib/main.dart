import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MouseMacroApp());
}

class MouseMacroApp extends StatelessWidget {
  const MouseMacroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'محاكي الماوس',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF6750A4),
        brightness: Brightness.dark,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _channel = MethodChannel('mouse_macro/input');
  String _status = 'جاري الاكتشاف...';
  bool _ready = false;
  bool _useRoot = false;

  @override
  void initState() {
    super.initState();
    _detectEnvironment();
  }

  Future<void> _detectEnvironment() async {
    try {
      final result = await _channel.invokeMethod<String>('detect');
      setState(() {
        _status = result ?? 'غير معروف';
        _ready = result == 'root' || result == 'shizuku';
        _useRoot = result == 'root';
      });
    } on PlatformException catch (e) {
      setState(() {
        _status = 'خطأ: ${e.message}';
        _ready = false;
      });
    }
  }

  Future<void> _run(String method, Map<String, int> args, String ok) async {
    try {
      await _channel.invokeMethod(method, args);
      _showSnack(ok);
    } catch (e) {
      _showSnack('فشل: $e');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Icon(
                      _ready ? Icons.check_circle : Icons.warning_amber,
                      size: 48,
                      color: _ready ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(height: 12),
                    Text(_status, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(_useRoot ? 'وضع Root' : (_ready ? 'وضع Shizuku' : 'غير جاهز')),
                    TextButton.icon(
                      onPressed: _detectEnvironment,
                      icon: const Icon(Icons.refresh),
                      label: const Text('إعادة الفحص'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _ready
                    ? () => _run('tap', {'x': 500, 'y': 1000}, 'تم النقر')
                    : null,
                icon: const Icon(Icons.touch_app),
                label: const Text('اختبار النقر'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _ready
                    ? () => _run('swipe',
                        {'x1': 500, 'y1': 1500, 'x2': 500, 'y2': 500, 'duration': 300},
                        'تم التمرير')
                    : null,
                icon: const Icon(Icons.swipe),
                label: const Text('اختبار التمرير'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _ready
                    ? () => _run('keyEvent', {'keyCode': 4}, 'تم إرسال زر الرجوع')
                    : null,
                icon: const Icon(Icons.keyboard),
                label: const Text('اختبار زر الرجوع'),
              ),
              const Spacer(),
              const Text(
                'يتطلب Shizuku أو Root. شغّل Shizuku أولاً.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
