import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});
  static const _items = [
    (
      "What happens to remaining balance next cycle?",
      "It carries over. Last cycle leftover is added to next cycle Net Cash, shown as Carried over. Overspend carries too, subtracting.",
      "ماذا يحدث للرصيد المتبقي في الدورة القادمة؟",
      "يُرحّل. فائض الدورة الماضية يُضاف لصافي نقد الدورة القادمة ويظهر كمرحّل. التجاوز يُرحّل أيضاً ويُخصم."
    ),
    (
      "What if I overspend a budget?",
      "Ring turns red, zoom shows over by amount and forecast. It eats Net Cash and carries to next cycle if total overspent.",
      "ماذا لو تجاوزت الميزانية؟",
      "تصبح الحلقة حمراء ويظهر التجاوز والتوقع. يأكل من صافي النقد ويُرحّل إن تجاوزت الإجمالي."
    ),
    (
      "How is Safe to spend today calculated?",
      "Net Cash divided by days left in your salary cycle.",
      "كيف يُحسب الآمن للصرف اليوم؟",
      "صافي النقد مقسوماً على الأيام المتبقية في دورة الراتب."
    ),
    (
      "Salary came early?",
      "When adding income or a bill, tick Count toward next salary cycle.",
      "الراتب جاء مبكراً؟",
      "عند إضافة دخل أو فاتورة، فعّل احسبه في دورة الراتب القادمة."
    ),
    (
      "Bank alerts: privacy and wrong category?",
      "Alerts are read on your phone only, from supported UAE bank apps, and you review before saving. Change category in review and Dirhami learns that merchant.",
      "تنبيهات البنك: الخصوصية وفئة خاطئة؟",
      "تُقرأ على هاتفك فقط من بنوك إمارات مدعومة وتراجع قبل الحفظ. غيّر الفئة وسيتعلم درهمي المتجر."
    ),
    (
      "Reminder did not fire?",
      "Turn on Alarms & reminders in Settings, allow notifications, and on some devices enable autostart / no battery restrictions.",
      "التذكير لم يعمل؟",
      "فعّل المنبهات والتذكيرات في الإعدادات واسمح بالإشعارات، وعلى بعض الأجهزة فعّل التشغيل التلقائي وبدون قيود بطارية."
    ),
    (
      "Forgot PIN?",
      "Use biometric or your recovery code on lock screen to reset PIN. Keep recovery code outside the app.",
      "نسيت الرقم السري؟",
      "استخدم البصمة أو رمز الاسترداد في شاشة القفل. احفظ رمز الاسترداد خارج التطبيق."
    ),
    (
      "Delete wallet or category?",
      "Category expenses move to Other. Wallet delete asks: move to Main or delete its data too.",
      "حذف محفظة أو فئة؟",
      "مصروفات الفئة تنتقل لأخرى. حذف المحفظة يسألك: نقل للرئيسية أو حذف بياناتها أيضاً."
    ),
    (
      "Where is my data? Backup safe?",
      "On your phone by default, no account. Backup files can contain financial data and may not be encrypted — keep them private.",
      "أين بياناتي؟ النسخة الاحتياطية آمنة؟",
      "على هاتفك افتراضياً بدون حساب. ملفات النسخ قد تحتوي بيانات مالية وقد لا تكون مشفرة — احفظها بخصوصية."
    ),
    (
      "Do debts affect budget?",
      "No. Debts are reference only and do not change Net Cash or Safe today.",
      "هل الديون تؤثر على الميزانية؟",
      "لا. الديون للمرجع فقط ولا تغيّر صافي النقد أو الآمن اليوم."
    ),
    (
      "Wallet currency conversion?",
      "Each wallet keeps its own currency code and flag. Amounts are not converted between wallets.",
      "تحويل عملة المحفظة؟",
      "كل محفظة بعملتها وعلمها. المبالغ لا تُحوّل بين المحافظ."
    ),
    (
      "Rent cheque cleared creates expense?",
      "No. Marking cleared only tracks the cheque. Add the rent expense separately or via bank alert.",
      "صرف شيك الإيجار ينشئ مصروفاً؟",
      "لا. التعليم كمصروف يتتبع الشيك فقط. أضف مصروف الإيجار منفصلاً أو عبر تنبيه البنك."
    )
  ];
  @override
  Widget build(BuildContext context) {
    final ar = context.watch<SettingsProvider>().isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'الأسئلة الشائعة' : 'FAQ')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final it in _items)
          Card(
              child: ExpansionTile(
            title: Text(ar ? it.$3 : it.$1),
            children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(ar ? it.$4 : it.$2)))
            ],
          )),
      ]),
    );
  }
}
