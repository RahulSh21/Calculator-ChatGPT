import 'dart:math' as math;

typedef Payment = ({
  int month,
  double payment,
  double principal,
  double interest,
  double balance,
});

typedef Loan = ({double instalment, double total, List<Payment> schedule});

Loan amortize(double principal, double annualPercent, int months) {
  if (!principal.isFinite ||
      principal <= 0 ||
      !annualPercent.isFinite ||
      annualPercent < 0 ||
      months < 1 ||
      months > 600) {
    throw const FormatException('Invalid loan details');
  }
  final rate = annualPercent / 1200;
  final discount = 1 - math.pow(1 + rate, -months).toDouble();
  final instalment = discount == 0
      ? principal / months
      : principal * rate / discount;
  if (!instalment.isFinite) throw const FormatException('Invalid loan result');
  var balance = principal;
  var total = 0.0;
  final schedule = <Payment>[];
  for (var month = 1; month <= months; month++) {
    final interest = balance * rate;
    final portion = month == months
        ? balance
        : math.min(balance, instalment - interest);
    final payment = portion + interest;
    balance -= portion;
    total += payment;
    schedule.add((
      month: month,
      payment: payment,
      principal: portion,
      interest: interest,
      balance: balance,
    ));
  }
  return (instalment: instalment, total: total, schedule: schedule);
}

double depositMaturity(
  double principal,
  double annualPercent,
  double years,
  int periodsPerYear,
) =>
    principal *
    math.pow(
      1 + annualPercent / (periodsPerYear * 100),
      years * periodsPerYear,
    );

/// Deposits occur at the beginning of each month. The rate is nominal annual.
double periodicInvestment(double deposit, double monthlyRate, int months) {
  final growth = math.pow(1 + monthlyRate, months).toDouble() - 1;
  return growth == 0
      ? deposit * months
      : deposit * growth / monthlyRate * (1 + monthlyRate);
}

/// Uses the monthly equivalent of a quarterly compounded annual rate.
double recurringDeposit(double deposit, double annualPercent, int months) =>
    periodicInvestment(
      deposit,
      math.pow(1 + annualPercent / 400, 1 / 3).toDouble() - 1,
      months,
    );

double simpleInterest(double principal, double percent, double years) =>
    principal * percent * years / 100;

double gstTotal(double amount, double percent, {required bool inclusive}) =>
    inclusive ? amount / (1 + percent / 100) : amount * (1 + percent / 100);
