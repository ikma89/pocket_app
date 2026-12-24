
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';
import '../widgets/pocket_icon.dart';

class TourScreen extends StatefulWidget {
  const TourScreen({super.key});
  @override
  State<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends State<TourScreen> {
  final _page = PageController();
  int _i = 0;
  // icon, EN title, EN body, AR title, AR body
  static const _steps = [
    ('shield','Safe to spend today 🎯','Your daily number. Stay under it and you reach salary day comfortably.','المبلغ الآمن للصرف اليوم 🎯','رقمك اليومي. ابقَ تحته وستصل ليوم الراتب براحة.'),
    ('coins','Set up your income 💰','More → Income & Bills → add salary. Set salary day in Settings so your cycle matches payday.','جهّز دخلك 💰','المزيد ← الدخل والفواتير ← أضف الراتب. حدّد يوم الراتب في الإعدادات لتطابق دورتك يوم القبض.'),
    ('receipt','Add bills & recurring 🧾','Rent, DEWA, phone, subscriptions, installments. Dirhami reminds you before they hit.','أضف الفواتير والمتكرر 🧾','إيجار، ديوا، هاتف، اشتراكات، أقساط. درهمي يذكّرك قبل موعدها.'),
    ('pie','Your budgets 📊','Tap a budget ring to zoom: pace, forecast, days left, safe per day.','ميزانياتك 📊','اضغط حلقة الميزانية للتكبير: السرعة والتوقع والأيام المتبقية والآمن يومياً.'),
    ('wallet','Add expense fast ⚡','Tap + , scan a receipt, or speak. Labels help you filter later.','أضف مصروفاً بسرعة ⚡','اضغط + أو امسح إيصالاً أو تحدث. التصنيفات تساعدك لاحقاً.'),
    ('shield','Bank alerts 🏦','Settings → turn on bank alerts. UAE bank notifications become expenses you review first. No bank password, ever.','تنبيهات البنك 🏦','الإعدادات ← فعّل تنبيهات البنك. إشعارات بنوك الإمارات تصبح مصروفات تراجعها أولاً. بدون كلمة مرور بنك أبداً.'),
    ('grid','More tab ✨','Rent cheques, zakat, money sent abroad, debts, stats — all here.','تبويب المزيد ✨','شيكات الإيجار والزكاة والتحويلات والديون والإحصائيات هنا.'),
    ('growth','Money Advisor 🧭','Unusual spend, subscription hunter, salary split and savings nudge watch your money quietly.','مستشار المال 🧭','الصرف غير المعتاد وصائد الاشتراكات وتقسيم الراتب وتنبيه الادخار يراقبون مالك بهدوء.'),
  ];

  Future<void> _finish() async {
    final box = await Hive.openBox('onboarding');
    await box.put('tourDone', true);
    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.watch<SettingsProvider>().isArabic;
    final last = _i == _steps.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(alignment: AlignmentDirectional.centerEnd,
            child: TextButton(onPressed: _finish, child: Text(S.of(context, 'tourSkip')))),
          Expanded(child: PageView.builder(
            controller: _page, itemCount: _steps.length,
            onPageChanged: (v) => setState(() => _i = v),
            itemBuilder: (context, i) {
              final s = _steps[i];
              return Padding(padding: const EdgeInsets.all(32),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  PocketIcon(s.$1, size: 96, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 32),
                  Text(ar ? s.$4 : s.$2, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  Text(ar ? s.$5 : s.$3, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                ]));
            })),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (int i = 0; i < _steps.length; i++)
              Container(width: i == _i ? 24 : 8, height: 8, margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(99),
                  color: i == _i ? Theme.of(context).colorScheme.primary : Colors.grey.withValues(alpha: 0.4))),
          ]),
          Padding(padding: const EdgeInsets.all(24),
            child: SizedBox(width: double.infinity,
              child: FilledButton(
                onPressed: last ? _finish : () => _page.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
                child: Text(S.of(context, last ? 'tourDone' : 'tourNext'))))),
        ]),
      ),
    );
  }
}
