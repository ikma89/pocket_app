import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';
import 'pocket_icon.dart';

class TipsCard extends StatefulWidget {
  const TipsCard({super.key});

  @override
  State<TipsCard> createState() => _TipsCardState();
}

class _TipsCardState extends State<TipsCard> {
  final _controller = PageController();
  int _index = 0;
  Timer? _timer;
  bool _holding = false;

  static const _tipsEn = [
    'Save part of your salary the day it arrives, before spending starts.',
    'Set aside a little every month for your next rent cheque.',
    'Check Safe to spend today before big purchases.',
    'Small daily costs add up — coffee and snacks count too.',
    'Review subscriptions every cycle. Cancel what you forgot.',
    'Keep an emergency fund of 3 months of expenses.',
    'Compare exchange rates before sending money abroad.',
    'Give charity regularly, even small amounts.',
  ];

  static const _tipsAr = [
    'ادخر جزءاً من راتبك يوم وصوله، قبل أن يبدأ الإنفاق.',
    'خصص مبلغاً صغيراً كل شهر لشيك الإيجار القادم.',
    'تحقق من الآمن للإنفاق اليوم قبل المشتريات الكبيرة.',
    'المصاريف اليومية الصغيرة تتراكم — القهوة والوجبات الخفيفة أيضاً.',
    'راجع اشتراكاتك كل دورة. ألغِ ما نسيته.',
    'احتفظ بصندوق طوارئ يكفي 3 أشهر من المصاريف.',
    'قارن أسعار الصرف قبل إرسال الأموال للخارج.',
    'تصدق بانتظام، حتى بمبالغ صغيرة.',
  ];

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_holding || !_controller.hasClients) return;
      final next = (_index + 1) % _tipsEn.length;
      _controller.animateToPage(next,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.watch<SettingsProvider>().isArabic;
    final tips = ar ? _tipsAr : _tipsEn;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PocketIcon('bulb',
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(S.tr(ar, 'moneyTips'),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onLongPressStart: (_) => setState(() => _holding = true),
              onLongPressEnd: (_) {
                setState(() => _holding = false);
                _startTimer();
              },
              child: SizedBox(
                height: 52,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: tips.length,
                  onPageChanged: (i) {
                    setState(() => _index = i);
                    _startTimer();
                  },
                  itemBuilder: (context, i) => Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(tips[i],
                        style:
                            const TextStyle(fontSize: 15, height: 1.4)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < tips.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _index
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant
                              .withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
