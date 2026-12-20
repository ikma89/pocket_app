/// Pocket translations. Add a key here, use S.t(context, 'key').
/// Missing Arabic falls back to English.
class S {
  static const _en = <String, String>{
    'settings': 'Settings',
    'money': 'Money',
    'manageBudgets': 'Manage Budgets',
    'manageCategories': 'Manage Budget Categories',
    'manageWallets': 'Manage Wallets',
    'salaryDay': 'Salary Day',
    'rentCheques': 'Rent Cheques',
    'zakat': 'Zakat Calculator',
    'sentAbroad': 'Money Sent Abroad',
    'bankAlerts': 'Bank Alerts',
    'language': 'Language',
    'home': 'Home',
    'expenses': 'Expenses',
    'savings': 'Savings',
    'calendar': 'Calendar',
    'spent': 'Spent',
    'leftInBudget': 'Left in Budget',
    'cashFlow': 'Cash Flow (This Month)',
    'spendingBreakdown': 'Spending Breakdown',
  };

  static const _ar = <String, String>{
    'settings': 'الإعدادات',
    'money': 'المال',
    'manageBudgets': 'إدارة الميزانيات',
    'manageCategories': 'إدارة فئات الميزانية',
    'manageWallets': 'إدارة المحافظ',
    'salaryDay': 'يوم الراتب',
    'rentCheques': 'شيكات الإيجار',
    'zakat': 'حاسبة الزكاة',
    'sentAbroad': 'المال المرسل للخارج',
    'bankAlerts': 'تنبيهات البنك',
    'language': 'اللغة',
    'home': 'الرئيسية',
    'expenses': 'المصروفات',
    'savings': 'المدخرات',
    'calendar': 'التقويم',
    'spent': 'المصروف',
    'leftInBudget': 'المتبقي من الميزانية',
    'cashFlow': 'التدفق النقدي (هذا الشهر)',
    'spendingBreakdown': 'توزيع المصروفات',
  };

  static String tr(bool arabic, String key) =>
      (arabic ? _ar[key] : null) ?? _en[key] ?? key;
}
