import 'dart:math';
import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import '../services/ad_manager.dart';
import '../services/sharing_service.dart';
import '../widgets/neon_pulse_animation.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen>
    with TickerProviderStateMixin {
  // Tab controller for calculator selection
  late TabController _tabController;
  
  // AdManager instance
  final AdManager _adManager = AdManager();
  
  // SharingService instance
  final SharingService _sharingService = SharingService();
  
  // Animation controllers
  late AnimationController _resultController;
  late Animation<double> _resultAnimation;
  bool _showResult = false;
  String _currentCalculatorName = 'FINANCE';

  // GST Calculator State
  final TextEditingController _gstOriginalController = TextEditingController();
  final TextEditingController _gstRateController = TextEditingController(text: '18');
  Decimal _gstAmount = Decimal.zero;
  Decimal _gstTotal = Decimal.zero;
  bool _gstCalculated = false;

  // Profit Margin Calculator State
  final TextEditingController _profitRevenueController = TextEditingController();
  final TextEditingController _profitCostController = TextEditingController();
  Decimal _profitAmount = Decimal.zero;
  Decimal _profitMargin = Decimal.zero;
  Decimal _markup = Decimal.zero;
  bool _profitCalculated = false;

  // ROI Calculator State
  final TextEditingController _roiInitialController = TextEditingController();
  final TextEditingController _roiFinalController = TextEditingController();
  final TextEditingController _roiYearsController = TextEditingController(text: '1');
  Decimal _roiReturn = Decimal.zero;
  Decimal _roiPercentage = Decimal.zero;
  Decimal _annualizedRoi = Decimal.zero;
  bool _roiCalculated = false;

  // EMI Calculator State
  final TextEditingController _emiLoanAmountController = TextEditingController();
  final TextEditingController _emiInterestRateController = TextEditingController(text: '10');
  final TextEditingController _emiTenureController = TextEditingController(text: '60');
  Decimal _emiMonthlyPayment = Decimal.zero;
  Decimal _emiTotalInterest = Decimal.zero;
  Decimal _emiTotalAmount = Decimal.zero;
  bool _emiCalculated = false;

  // Simple Interest Calculator State
  final TextEditingController _siPrincipalController = TextEditingController();
  final TextEditingController _siRateController = TextEditingController(text: '10');
  final TextEditingController _siTimeController = TextEditingController(text: '1');
  Decimal _siInterest = Decimal.zero;
  Decimal _siTotalAmount = Decimal.zero;
  bool _siCalculated = false;

  // Compound Interest Calculator State
  final TextEditingController _ciPrincipalController = TextEditingController();
  final TextEditingController _ciRateController = TextEditingController(text: '10');
  final TextEditingController _ciTimeController = TextEditingController(text: '1');
  final TextEditingController _ciCompoundsController = TextEditingController(text: '1');
  Decimal _ciInterest = Decimal.zero;
  Decimal _ciTotalAmount = Decimal.zero;
  bool _ciCalculated = false;

  // Tip Calculator State
  final TextEditingController _tipBillController = TextEditingController();
  final TextEditingController _tipPercentController = TextEditingController(text: '15');
  final TextEditingController _tipPeopleController = TextEditingController(text: '1');
  Decimal _tipAmount = Decimal.zero;
  Decimal _tipTotal = Decimal.zero;
  Decimal _tipPerPerson = Decimal.zero;
  bool _tipCalculated = false;

  // Split Calculator State
  final TextEditingController _splitTotalController = TextEditingController();
  final TextEditingController _splitPeopleController = TextEditingController(text: '2');
  Decimal _splitAmountPerPerson = Decimal.zero;
  bool _splitCalculated = false;

  @override
  void initState() {
    super.initState();
    
    // Initialize ads
    _adManager.initialize();
    
    // Tab controller
    _tabController = TabController(
      length: 8,
      vsync: this,
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _showResult = false;
          _currentCalculatorName = _getCalculatorName(_tabController.index);
        });
      }
    });
    
    // Result animation controller
    _resultController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _resultAnimation = CurvedAnimation(
      parent: _resultController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _resultController.dispose();
    _gstOriginalController.dispose();
    _gstRateController.dispose();
    _profitRevenueController.dispose();
    _profitCostController.dispose();
    _roiInitialController.dispose();
    _roiFinalController.dispose();
    _roiYearsController.dispose();
    _emiLoanAmountController.dispose();
    _emiInterestRateController.dispose();
    _emiTenureController.dispose();
    _siPrincipalController.dispose();
    _siRateController.dispose();
    _siTimeController.dispose();
    _ciPrincipalController.dispose();
    _ciRateController.dispose();
    _ciTimeController.dispose();
    _ciCompoundsController.dispose();
    _tipBillController.dispose();
    _tipPercentController.dispose();
    _tipPeopleController.dispose();
    _splitTotalController.dispose();
    _splitPeopleController.dispose();
    super.dispose();
  }

  // ==================== GST Calculator ====================
  
  void _calculateGST() {
    try {
      final Decimal original = _gstOriginalController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_gstOriginalController.text);
      final Decimal rate = _gstRateController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_gstRateController.text);
      
      // Convert to double for calculation, then back to Decimal
      final Decimal gstAmount = Decimal.parse(
          (original.toDouble() * rate.toDouble() / 100.0).toStringAsFixed(2)
      );
      final Decimal total = original + gstAmount;
      
      setState(() {
        _gstAmount = gstAmount;
        _gstTotal = total;
        _gstCalculated = true;
      });
      _triggerResultAnimation();
      _trackAdOperation();
    } catch (e) {
      _showErrorSnackBar('Invalid input. Please enter valid numbers.');
    }
  }

  void _clearGST() {
    setState(() {
      _gstOriginalController.clear();
      _gstRateController.text = '18';
      _gstAmount = Decimal.zero;
      _gstTotal = Decimal.zero;
      _gstCalculated = false;
      _showResult = false;
    });
  }

  void _shareGST() {
    if (!_gstCalculated) {
      _showErrorSnackBar('Calculate GST first');
      return;
    }
    
    final results = {
      'Original Amount': _formatCurrency(_gstAmount + _gstTotal - _gstAmount),
      'GST Rate': '${_gstRateController.text}%',
      'GST Amount': _formatCurrency(_gstAmount),
      'Total Amount': _formatCurrency(_gstTotal),
    };
    
    final content = _sharingService.formatFinanceResult(
      calculatorName: 'GST Calculator',
      results: results,
    );
    
    _sharingService.shareResult(
      context: context,
      title: 'GST Calculation',
      content: content,
      subject: 'GST Calculation Result',
    );
  }

  // ==================== Profit Margin Calculator ====================
  
  void _calculateProfitMargin() {
    try {
      final Decimal revenue = _profitRevenueController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_profitRevenueController.text);
      final Decimal cost = _profitCostController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_profitCostController.text);
      
      if (revenue <= Decimal.zero) {
        _showErrorSnackBar('Revenue must be greater than zero');
        return;
      }
      
      final Decimal profit = revenue - cost;
      // Convert to double for division, then back to Decimal
      final Decimal margin = Decimal.parse(
          ((profit.toDouble() / revenue.toDouble()) * 100.0).toStringAsFixed(2)
      );
      final Decimal markup = cost > Decimal.zero 
          ? Decimal.parse(((profit.toDouble() / cost.toDouble()) * 100.0).toStringAsFixed(2))
          : Decimal.zero;
      
      setState(() {
        _profitAmount = profit;
        _profitMargin = margin;
        _markup = markup;
        _profitCalculated = true;
      });
      _triggerResultAnimation();
      _trackAdOperation();
    } catch (e) {
      _showErrorSnackBar('Invalid input. Please enter valid numbers.');
    }
  }

  void _clearProfitMargin() {
    setState(() {
      _profitRevenueController.clear();
      _profitCostController.clear();
      _profitAmount = Decimal.zero;
      _profitMargin = Decimal.zero;
      _markup = Decimal.zero;
      _profitCalculated = false;
      _showResult = false;
    });
  }

  void _shareProfitMargin() {
    if (!_profitCalculated) {
      _showErrorSnackBar('Calculate profit margin first');
      return;
    }
    
    final results = {
      'Revenue': _formatCurrency(Decimal.parse(_profitRevenueController.text)),
      'Cost': _formatCurrency(Decimal.parse(_profitCostController.text)),
      'Profit': _formatCurrency(_profitAmount),
      'Profit Margin': '${_profitMargin.toStringAsFixed(2)}%',
      'Markup': '${_markup.toStringAsFixed(2)}%',
    };
    
    final content = _sharingService.formatFinanceResult(
      calculatorName: 'Profit Margin Calculator',
      results: results,
    );
    
    _sharingService.shareResult(
      context: context,
      title: 'Profit Margin Calculation',
      content: content,
      subject: 'Profit Margin Result',
    );
  }

  // ==================== ROI Calculator ====================
  
  void _calculateROI() {
    try {
      final Decimal initial = _roiInitialController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_roiInitialController.text);
      final Decimal finalValue = _roiFinalController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_roiFinalController.text);
      final Decimal years = _roiYearsController.text.isEmpty
          ? Decimal.one
          : Decimal.parse(_roiYearsController.text);
      
      if (initial <= Decimal.zero) {
        _showErrorSnackBar('Initial investment must be greater than zero');
        return;
      }
      
      if (years <= Decimal.zero) {
        _showErrorSnackBar('Time period must be greater than zero');
        return;
      }
      
      final Decimal returnAmount = finalValue - initial;
      // Convert to double for division, then back to Decimal
      final Decimal roiPercentage = Decimal.parse(
          ((returnAmount.toDouble() / initial.toDouble()) * 100.0).toStringAsFixed(2)
      );
      
      // Annualized ROI: (1 + ROI)^(1/years) - 1
      final double base = 1.0 + (roiPercentage.toDouble() / 100.0);
      final double yearsDouble = years.toDouble();
      final double annualizedValue = pow(base, 1.0 / yearsDouble) - 1.0;
      final Decimal annualized = Decimal.parse((annualizedValue * 100.0).toStringAsFixed(2));
      
      setState(() {
        _roiReturn = returnAmount;
        _roiPercentage = roiPercentage;
        _annualizedRoi = annualized;
        _roiCalculated = true;
      });
      _triggerResultAnimation();
      _trackAdOperation();
    } catch (e) {
      _showErrorSnackBar('Invalid input. Please enter valid numbers.');
    }
  }

  void _clearROI() {
    setState(() {
      _roiInitialController.clear();
      _roiFinalController.clear();
      _roiYearsController.text = '1';
      _roiReturn = Decimal.zero;
      _roiPercentage = Decimal.zero;
      _annualizedRoi = Decimal.zero;
      _roiCalculated = false;
      _showResult = false;
    });
  }

  void _shareROI() {
    if (!_roiCalculated) {
      _showErrorSnackBar('Calculate ROI first');
      return;
    }
    
    final results = {
      'Initial Investment': _formatCurrency(Decimal.parse(_roiInitialController.text)),
      'Final Value': _formatCurrency(Decimal.parse(_roiFinalController.text)),
      'Return': _formatCurrency(_roiReturn),
      'ROI': '${_roiPercentage.toStringAsFixed(2)}%',
      'Time Period': '${_roiYearsController.text} year(s)',
      'Annualized ROI': '${_annualizedRoi.toStringAsFixed(2)}%',
    };
    
    final content = _sharingService.formatFinanceResult(
      calculatorName: 'ROI Calculator',
      results: results,
    );
    
    _sharingService.shareResult(
      context: context,
      title: 'ROI Calculation',
      content: content,
      subject: 'ROI Calculation Result',
    );
  }

  // ==================== EMI Calculator ====================
  
  void _calculateEMI() {
    try {
      final Decimal loanAmount = _emiLoanAmountController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_emiLoanAmountController.text);
      final Decimal interestRate = _emiInterestRateController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_emiInterestRateController.text);
      final Decimal tenureMonths = _emiTenureController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_emiTenureController.text);
      
      if (loanAmount <= Decimal.zero) {
        _showErrorSnackBar('Loan amount must be greater than zero');
        return;
      }
      
      if (interestRate <= Decimal.zero) {
        _showErrorSnackBar('Interest rate must be greater than zero');
        return;
      }
      
      if (tenureMonths <= Decimal.zero) {
        _showErrorSnackBar('Tenure must be greater than zero');
        return;
      }
      
      // Convert annual interest rate to monthly and percentage to decimal
      final double monthlyRate = (interestRate.toDouble() / 100.0) / 12.0;
      final int months = tenureMonths.toDouble().toInt();
      
      // EMI formula: P * r * (1 + r)^n / ((1 + r)^n - 1)
      final double principal = loanAmount.toDouble();
      final double factor = pow(1.0 + monthlyRate, months).toDouble();
      final double emi = (principal * monthlyRate * factor) / (factor - 1.0);
      
      // Calculate total amount and total interest
      final double totalAmount = emi * months;
      final double totalInterest = totalAmount - principal;
      
      setState(() {
        _emiMonthlyPayment = Decimal.parse(emi.toStringAsFixed(2));
        _emiTotalInterest = Decimal.parse(totalInterest.toStringAsFixed(2));
        _emiTotalAmount = Decimal.parse(totalAmount.toStringAsFixed(2));
        _emiCalculated = true;
      });
      _triggerResultAnimation();
      _trackAdOperation();
    } catch (e) {
      _showErrorSnackBar('Invalid input. Please enter valid numbers.');
    }
  }

  void _clearEMI() {
    setState(() {
      _emiLoanAmountController.clear();
      _emiInterestRateController.text = '10';
      _emiTenureController.text = '60';
      _emiMonthlyPayment = Decimal.zero;
      _emiTotalInterest = Decimal.zero;
      _emiTotalAmount = Decimal.zero;
      _emiCalculated = false;
      _showResult = false;
    });
  }

  void _shareEMI() {
    if (!_emiCalculated) {
      _showErrorSnackBar('Calculate EMI first');
      return;
    }
    
    final results = {
      'Loan Amount': _formatCurrency(Decimal.parse(_emiLoanAmountController.text)),
      'Interest Rate': '${_emiInterestRateController.text}%',
      'Tenure': '${_emiTenureController.text} months',
      'Monthly EMI': _formatCurrency(_emiMonthlyPayment),
      'Total Interest': _formatCurrency(_emiTotalInterest),
      'Total Amount': _formatCurrency(_emiTotalAmount),
    };
    
    final content = _sharingService.formatFinanceResult(
      calculatorName: 'EMI Calculator',
      results: results,
    );
    
    _sharingService.shareResult(
      context: context,
      title: 'EMI Calculation',
      content: content,
      subject: 'EMI Calculation Result',
    );
  }

  // ==================== Simple Interest Calculator ====================
  
  void _calculateSimpleInterest() {
    try {
      final Decimal principal = _siPrincipalController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_siPrincipalController.text);
      final Decimal rate = _siRateController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_siRateController.text);
      final Decimal time = _siTimeController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_siTimeController.text);
      
      if (principal <= Decimal.zero) {
        _showErrorSnackBar('Principal amount must be greater than zero');
        return;
      }
      
      if (rate <= Decimal.zero) {
        _showErrorSnackBar('Interest rate must be greater than zero');
        return;
      }
      
      if (time <= Decimal.zero) {
        _showErrorSnackBar('Time period must be greater than zero');
        return;
      }
      
      // Simple Interest formula: SI = (P * R * T) / 100
      final double si = (principal.toDouble() * rate.toDouble() * time.toDouble()) / 100.0;
      final Decimal interest = Decimal.parse(si.toStringAsFixed(2));
      final Decimal totalAmount = principal + interest;
      
      setState(() {
        _siInterest = interest;
        _siTotalAmount = totalAmount;
        _siCalculated = true;
      });
      _triggerResultAnimation();
      _trackAdOperation();
    } catch (e) {
      _showErrorSnackBar('Invalid input. Please enter valid numbers.');
    }
  }

  void _clearSimpleInterest() {
    setState(() {
      _siPrincipalController.clear();
      _siRateController.text = '10';
      _siTimeController.text = '1';
      _siInterest = Decimal.zero;
      _siTotalAmount = Decimal.zero;
      _siCalculated = false;
      _showResult = false;
    });
  }

  void _shareSimpleInterest() {
    if (!_siCalculated) {
      _showErrorSnackBar('Calculate Simple Interest first');
      return;
    }
    
    final results = {
      'Principal Amount': _formatCurrency(Decimal.parse(_siPrincipalController.text)),
      'Interest Rate': '${_siRateController.text}% per annum',
      'Time Period': '${_siTimeController.text} year(s)',
      'Interest': _formatCurrency(_siInterest),
      'Total Amount': _formatCurrency(_siTotalAmount),
    };
    
    final content = _sharingService.formatFinanceResult(
      calculatorName: 'Simple Interest Calculator',
      results: results,
    );
    
    _sharingService.shareResult(
      context: context,
      title: 'Simple Interest Calculation',
      content: content,
      subject: 'Simple Interest Result',
    );
  }

  // ==================== Compound Interest Calculator ====================
  
  void _calculateCompoundInterest() {
    try {
      final Decimal principal = _ciPrincipalController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_ciPrincipalController.text);
      final Decimal rate = _ciRateController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_ciRateController.text);
      final Decimal time = _ciTimeController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_ciTimeController.text);
      final Decimal compounds = _ciCompoundsController.text.isEmpty
          ? Decimal.one
          : Decimal.parse(_ciCompoundsController.text);
      
      if (principal <= Decimal.zero) {
        _showErrorSnackBar('Principal amount must be greater than zero');
        return;
      }
      
      if (rate <= Decimal.zero) {
        _showErrorSnackBar('Interest rate must be greater than zero');
        return;
      }
      
      if (time <= Decimal.zero) {
        _showErrorSnackBar('Time period must be greater than zero');
        return;
      }
      
      if (compounds <= Decimal.zero) {
        _showErrorSnackBar('Compounds per year must be greater than zero');
        return;
      }
      
      // Compound Interest formula: A = P * (1 + r/n)^(n*t)
      // where n = compounds per year, r = annual rate, t = years
      final double r = rate.toDouble() / 100.0;
      final double n = compounds.toDouble();
      final double t = time.toDouble();
      final double amount = principal.toDouble() * pow(1.0 + r / n, n * t);
      final double ci = amount - principal.toDouble();
      
      final Decimal totalAmount = Decimal.parse(amount.toStringAsFixed(2));
      final Decimal interest = Decimal.parse(ci.toStringAsFixed(2));
      
      setState(() {
        _ciInterest = interest;
        _ciTotalAmount = totalAmount;
        _ciCalculated = true;
      });
      _triggerResultAnimation();
      _trackAdOperation();
    } catch (e) {
      _showErrorSnackBar('Invalid input. Please enter valid numbers.');
    }
  }

  void _clearCompoundInterest() {
    setState(() {
      _ciPrincipalController.clear();
      _ciRateController.text = '10';
      _ciTimeController.text = '1';
      _ciCompoundsController.text = '1';
      _ciInterest = Decimal.zero;
      _ciTotalAmount = Decimal.zero;
      _ciCalculated = false;
      _showResult = false;
    });
  }

  void _shareCompoundInterest() {
    if (!_ciCalculated) {
      _showErrorSnackBar('Calculate Compound Interest first');
      return;
    }
    
    final results = {
      'Principal Amount': _formatCurrency(Decimal.parse(_ciPrincipalController.text)),
      'Interest Rate': '${_ciRateController.text}% per annum',
      'Compounds per Year': _ciCompoundsController.text,
      'Time Period': '${_ciTimeController.text} year(s)',
      'Interest': _formatCurrency(_ciInterest),
      'Total Amount': _formatCurrency(_ciTotalAmount),
    };
    
    final content = _sharingService.formatFinanceResult(
      calculatorName: 'Compound Interest Calculator',
      results: results,
    );
    
    _sharingService.shareResult(
      context: context,
      title: 'Compound Interest Calculation',
      content: content,
      subject: 'Compound Interest Result',
    );
  }

  // ==================== Tip Calculator ====================
  
  void _calculateTip() {
    try {
      final Decimal bill = _tipBillController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_tipBillController.text);
      final Decimal percent = _tipPercentController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_tipPercentController.text);
      final Decimal people = _tipPeopleController.text.isEmpty
          ? Decimal.one
          : Decimal.parse(_tipPeopleController.text);
      
      if (bill <= Decimal.zero) {
        _showErrorSnackBar('Bill amount must be greater than zero');
        return;
      }
      
      if (percent < Decimal.zero) {
        _showErrorSnackBar('Tip percentage cannot be negative');
        return;
      }
      
      if (people <= Decimal.zero) {
        _showErrorSnackBar('Number of people must be greater than zero');
        return;
      }
      
      // Calculate tip amount: bill * (percent / 100)
      final Decimal tipAmount = Decimal.parse(
          (bill.toDouble() * percent.toDouble() / 100.0).toStringAsFixed(2)
      );
      final Decimal total = bill + tipAmount;
      final Decimal perPerson = Decimal.parse(
          (total.toDouble() / people.toDouble()).toStringAsFixed(2)
      );
      
      setState(() {
        _tipAmount = tipAmount;
        _tipTotal = total;
        _tipPerPerson = perPerson;
        _tipCalculated = true;
      });
      _triggerResultAnimation();
      _trackAdOperation();
    } catch (e) {
      _showErrorSnackBar('Invalid input. Please enter valid numbers.');
    }
  }

  void _clearTip() {
    setState(() {
      _tipBillController.clear();
      _tipPercentController.text = '15';
      _tipPeopleController.text = '1';
      _tipAmount = Decimal.zero;
      _tipTotal = Decimal.zero;
      _tipPerPerson = Decimal.zero;
      _tipCalculated = false;
      _showResult = false;
    });
  }

  void _shareTip() {
    if (!_tipCalculated) {
      _showErrorSnackBar('Calculate tip first');
      return;
    }
    
    final results = {
      'Bill Amount': _formatCurrency(Decimal.parse(_tipBillController.text)),
      'Tip Percentage': '${_tipPercentController.text}%',
      'Tip Amount': _formatCurrency(_tipAmount),
      'Total Amount': _formatCurrency(_tipTotal),
      'Number of People': _tipPeopleController.text,
      'Per Person': _formatCurrency(_tipPerPerson),
    };
    
    final content = _sharingService.formatFinanceResult(
      calculatorName: 'Tip Calculator',
      results: results,
    );
    
    _sharingService.shareResult(
      context: context,
      title: 'Tip Calculation',
      content: content,
      subject: 'Tip Calculation Result',
    );
  }

  // ==================== Split Calculator ====================
  
  void _calculateSplit() {
    try {
      final Decimal total = _splitTotalController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_splitTotalController.text);
      final Decimal people = _splitPeopleController.text.isEmpty
          ? Decimal.zero
          : Decimal.parse(_splitPeopleController.text);
      
      if (total <= Decimal.zero) {
        _showErrorSnackBar('Total amount must be greater than zero');
        return;
      }
      
      if (people <= Decimal.zero) {
        _showErrorSnackBar('Number of people must be greater than zero');
        return;
      }
      
      final Decimal amountPerPerson = Decimal.parse(
          (total.toDouble() / people.toDouble()).toStringAsFixed(2)
      );
      
      setState(() {
        _splitAmountPerPerson = amountPerPerson;
        _splitCalculated = true;
      });
      _triggerResultAnimation();
      _trackAdOperation();
    } catch (e) {
      _showErrorSnackBar('Invalid input. Please enter valid numbers.');
    }
  }

  void _clearSplit() {
    setState(() {
      _splitTotalController.clear();
      _splitPeopleController.text = '2';
      _splitAmountPerPerson = Decimal.zero;
      _splitCalculated = false;
      _showResult = false;
    });
  }

  void _shareSplit() {
    if (!_splitCalculated) {
      _showErrorSnackBar('Calculate split first');
      return;
    }
    
    final results = {
      'Total Amount': _formatCurrency(Decimal.parse(_splitTotalController.text)),
      'Number of People': _splitPeopleController.text,
      'Per Person': _formatCurrency(_splitAmountPerPerson),
    };
    
    final content = _sharingService.formatFinanceResult(
      calculatorName: 'Split Calculator',
      results: results,
    );
    
    _sharingService.shareResult(
      context: context,
      title: 'Split Calculation',
      content: content,
      subject: 'Split Calculation Result',
    );
  }

  // ==================== Shared Methods ====================
  
  void _triggerResultAnimation() {
    setState(() {
      _showResult = true;
    });
    _resultController.reset();
    _resultController.forward();
  }

  Future<void> _trackAdOperation() async {
    await _adManager.trackOperation(context);
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFFf44336),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _getCalculatorName(int index) {
    switch (index) {
      case 0:
        return 'GST';
      case 1:
        return 'PROFIT MARGIN';
      case 2:
        return 'ROI';
      case 3:
        return 'EMI';
      case 4:
        return 'SIMPLE INTEREST';
      case 5:
        return 'COMPOUND INTEREST';
      case 6:
        return 'TIP';
      case 7:
        return 'SPLIT';
      default:
        return 'FINANCE';
    }
  }

  String _formatCurrency(Decimal value) {
    if (value == Decimal.zero) return '0.00';
    
    final result = value.toStringAsFixed(2);
    if (result.contains('.')) {
      final parts = result.split('.');
      final integerPart = parts[0].replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (match) => '${match[1]},',
      );
      return '$integerPart.${parts[1]}';
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF000000), // Pure Black
      ),
      child: Column(
        children: [
          // Header with tabs
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Title
                Text(
                  _currentCalculatorName,
                  style: const TextStyle(
                    color: Color(0xFF00f3ff),
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 4,
                    shadows: [
                      Shadow(
                        color: Color(0xFF00f3ff),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Tab bar
                Container(
                  decoration: BoxDecoration(
                    color: const Color.fromRGBO(26, 26, 46, 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicator: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00f3ff), Color(0xFFbc13fe)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    labelColor: Colors.black,
                    unselectedLabelColor: const Color(0xFF00f3ff),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: 12,
                    ),
                    tabs: const [
                      Tab(text: 'GST'),
                      Tab(text: 'Profit Margin'),
                      Tab(text: 'ROI'),
                      Tab(text: 'EMI'),
                      Tab(text: 'Simple'),
                      Tab(text: 'Compound'),
                      Tab(text: 'Tip'),
                      Tab(text: 'Split'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Calculator content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGSTCalculator(),
                _buildProfitMarginCalculator(),
                _buildROICalculator(),
                _buildEMICalculator(),
                _buildSimpleInterestCalculator(),
                _buildCompoundInterestCalculator(),
                _buildTipCalculator(),
                _buildSplitCalculator(),
              ],
            ),
          ),
          
          // Banner Ad
          _adManager.getBannerAdWidget(),
        ],
      ),
    );
  }

  // ==================== GST Calculator UI ====================
  
  Widget _buildGSTCalculator() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Input fields
          _buildInputField(
            controller: _gstOriginalController,
            label: 'Original Amount',
            hint: 'Enter amount',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_gstCalculated) {
                setState(() {
                  _gstCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _gstRateController,
            label: 'GST Rate (%)',
            hint: 'Enter percentage',
            suffix: const Text(
              '%',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_gstCalculated) {
                setState(() {
                  _gstCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 24),
          
          // Action buttons
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: 'Calculate',
                  icon: Icons.calculate,
                  color: const Color(0xFF00f3ff),
                  onPressed: _calculateGST,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  label: 'Clear',
                  icon: Icons.clear,
                  color: const Color(0xFFf44336),
                  onPressed: _clearGST,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Results panel
          if (_showResult && _gstCalculated)
            FadeTransition(
              opacity: _resultAnimation,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromRGBO(0, 243, 255, 0.1),
                      const Color.fromRGBO(188, 19, 254, 0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color.fromRGBO(0, 243, 255, 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 243, 255, 0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Calculation Results',
                      style: TextStyle(
                        color: Color(0xFF00f3ff),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildResultRow(
                      'GST Amount',
                      _formatCurrency(_gstAmount),
                      const Color(0xFFbc13fe),
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Total Amount',
                      _formatCurrency(_gstTotal),
                      const Color(0xFF00f3ff),
                      isTotal: true,
                    ),
                    const SizedBox(height: 16),
                    _buildShareButton(_shareGST),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==================== Profit Margin Calculator UI ====================
  
  Widget _buildProfitMarginCalculator() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputField(
            controller: _profitRevenueController,
            label: 'Revenue',
            hint: 'Enter total revenue',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_profitCalculated) {
                setState(() {
                  _profitCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _profitCostController,
            label: 'Cost',
            hint: 'Enter total cost',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_profitCalculated) {
                setState(() {
                  _profitCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 24),
          
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: 'Calculate',
                  icon: Icons.calculate,
                  color: const Color(0xFF00f3ff),
                  onPressed: _calculateProfitMargin,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  label: 'Clear',
                  icon: Icons.clear,
                  color: const Color(0xFFf44336),
                  onPressed: _clearProfitMargin,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          if (_showResult && _profitCalculated)
            FadeTransition(
              opacity: _resultAnimation,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromRGBO(0, 243, 255, 0.1),
                      const Color.fromRGBO(188, 19, 254, 0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color.fromRGBO(0, 243, 255, 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 243, 255, 0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Calculation Results',
                      style: TextStyle(
                        color: Color(0xFF00f3ff),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildResultRow(
                      'Profit',
                      _formatCurrency(_profitAmount),
                      _profitAmount >= Decimal.zero
                          ? const Color(0xFF00ff88)
                          : const Color(0xFFf44336),
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Profit Margin',
                      '${_profitMargin.toStringAsFixed(2)}%',
                      const Color(0xFFbc13fe),
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Markup',
                      '${_markup.toStringAsFixed(2)}%',
                      const Color(0xFF00f3ff),
                    ),
                    const SizedBox(height: 16),
                    _buildShareButton(_shareProfitMargin),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==================== ROI Calculator UI ====================
  
  Widget _buildROICalculator() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputField(
            controller: _roiInitialController,
            label: 'Initial Investment',
            hint: 'Enter initial investment',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_roiCalculated) {
                setState(() {
                  _roiCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _roiFinalController,
            label: 'Final Value',
            hint: 'Enter final value',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_roiCalculated) {
                setState(() {
                  _roiCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _roiYearsController,
            label: 'Time Period (Years)',
            hint: 'Enter years',
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_roiCalculated) {
                setState(() {
                  _roiCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 24),
          
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: 'Calculate',
                  icon: Icons.calculate,
                  color: const Color(0xFF00f3ff),
                  onPressed: _calculateROI,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  label: 'Clear',
                  icon: Icons.clear,
                  color: const Color(0xFFf44336),
                  onPressed: _clearROI,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          if (_showResult && _roiCalculated)
            FadeTransition(
              opacity: _resultAnimation,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromRGBO(0, 243, 255, 0.1),
                      const Color.fromRGBO(188, 19, 254, 0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color.fromRGBO(0, 243, 255, 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 243, 255, 0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Calculation Results',
                      style: TextStyle(
                        color: Color(0xFF00f3ff),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildResultRow(
                      'Return',
                      _formatCurrency(_roiReturn),
                      _roiReturn >= Decimal.zero
                          ? const Color(0xFF00ff88)
                          : const Color(0xFFf44336),
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'ROI',
                      '${_roiPercentage.toStringAsFixed(2)}%',
                      const Color(0xFFbc13fe),
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Annualized ROI',
                      '${_annualizedRoi.toStringAsFixed(2)}%',
                      const Color(0xFF00f3ff),
                    ),
                    const SizedBox(height: 16),
                    _buildShareButton(_shareROI),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==================== EMI Calculator UI ====================
  
  Widget _buildEMICalculator() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputField(
            controller: _emiLoanAmountController,
            label: 'Loan Amount',
            hint: 'Enter loan amount',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_emiCalculated) {
                setState(() {
                  _emiCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _emiInterestRateController,
            label: 'Interest Rate (% per annum)',
            hint: 'Enter interest rate',
            suffix: const Text(
              '%',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_emiCalculated) {
                setState(() {
                  _emiCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _emiTenureController,
            label: 'Loan Tenure (Months)',
            hint: 'Enter tenure in months',
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_emiCalculated) {
                setState(() {
                  _emiCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 24),
          
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: 'Calculate',
                  icon: Icons.calculate,
                  color: const Color(0xFF00f3ff),
                  onPressed: _calculateEMI,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  label: 'Clear',
                  icon: Icons.clear,
                  color: const Color(0xFFf44336),
                  onPressed: _clearEMI,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          if (_showResult && _emiCalculated)
            FadeTransition(
              opacity: _resultAnimation,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromRGBO(0, 243, 255, 0.1),
                      const Color.fromRGBO(188, 19, 254, 0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color.fromRGBO(0, 243, 255, 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 243, 255, 0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Calculation Results',
                      style: TextStyle(
                        color: Color(0xFF00f3ff),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildResultRow(
                      'Monthly EMI',
                      _formatCurrency(_emiMonthlyPayment),
                      const Color(0xFF00f3ff),
                      isTotal: true,
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Total Interest',
                      _formatCurrency(_emiTotalInterest),
                      const Color(0xFFbc13fe),
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Total Amount',
                      _formatCurrency(_emiTotalAmount),
                      const Color(0xFF00ff88),
                    ),
                    const SizedBox(height: 16),
                    _buildShareButton(_shareEMI),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==================== Simple Interest Calculator UI ====================
  
  Widget _buildSimpleInterestCalculator() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputField(
            controller: _siPrincipalController,
            label: 'Principal Amount',
            hint: 'Enter principal amount',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_siCalculated) {
                setState(() {
                  _siCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _siRateController,
            label: 'Interest Rate (% per annum)',
            hint: 'Enter interest rate',
            suffix: const Text(
              '%',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_siCalculated) {
                setState(() {
                  _siCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _siTimeController,
            label: 'Time Period (Years)',
            hint: 'Enter time in years',
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_siCalculated) {
                setState(() {
                  _siCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 24),
          
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: 'Calculate',
                  icon: Icons.calculate,
                  color: const Color(0xFF00f3ff),
                  onPressed: _calculateSimpleInterest,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  label: 'Clear',
                  icon: Icons.clear,
                  color: const Color(0xFFf44336),
                  onPressed: _clearSimpleInterest,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          if (_showResult && _siCalculated)
            FadeTransition(
              opacity: _resultAnimation,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromRGBO(0, 243, 255, 0.1),
                      const Color.fromRGBO(188, 19, 254, 0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color.fromRGBO(0, 243, 255, 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 243, 255, 0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Calculation Results',
                      style: TextStyle(
                        color: Color(0xFF00f3ff),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildResultRow(
                      'Interest',
                      _formatCurrency(_siInterest),
                      const Color(0xFFbc13fe),
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Total Amount',
                      _formatCurrency(_siTotalAmount),
                      const Color(0xFF00f3ff),
                      isTotal: true,
                    ),
                    const SizedBox(height: 16),
                    _buildShareButton(_shareSimpleInterest),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==================== Compound Interest Calculator UI ====================
  
  Widget _buildCompoundInterestCalculator() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputField(
            controller: _ciPrincipalController,
            label: 'Principal Amount',
            hint: 'Enter principal amount',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_ciCalculated) {
                setState(() {
                  _ciCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _ciRateController,
            label: 'Interest Rate (% per annum)',
            hint: 'Enter interest rate',
            suffix: const Text(
              '%',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_ciCalculated) {
                setState(() {
                  _ciCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _ciTimeController,
            label: 'Time Period (Years)',
            hint: 'Enter time in years',
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_ciCalculated) {
                setState(() {
                  _ciCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _ciCompoundsController,
            label: 'Compounds per Year',
            hint: 'Enter compounds per year (e.g., 1 for annual, 12 for monthly)',
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_ciCalculated) {
                setState(() {
                  _ciCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 24),
          
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: 'Calculate',
                  icon: Icons.calculate,
                  color: const Color(0xFF00f3ff),
                  onPressed: _calculateCompoundInterest,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  label: 'Clear',
                  icon: Icons.clear,
                  color: const Color(0xFFf44336),
                  onPressed: _clearCompoundInterest,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          if (_showResult && _ciCalculated)
            FadeTransition(
              opacity: _resultAnimation,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromRGBO(0, 243, 255, 0.1),
                      const Color.fromRGBO(188, 19, 254, 0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color.fromRGBO(0, 243, 255, 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 243, 255, 0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Calculation Results',
                      style: TextStyle(
                        color: Color(0xFF00f3ff),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildResultRow(
                      'Interest',
                      _formatCurrency(_ciInterest),
                      const Color(0xFFbc13fe),
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Total Amount',
                      _formatCurrency(_ciTotalAmount),
                      const Color(0xFF00f3ff),
                      isTotal: true,
                    ),
                    const SizedBox(height: 16),
                    _buildShareButton(_shareCompoundInterest),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==================== Tip Calculator UI ====================
  
  Widget _buildTipCalculator() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputField(
            controller: _tipBillController,
            label: 'Bill Amount',
            hint: 'Enter bill amount',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_tipCalculated) {
                setState(() {
                  _tipCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _tipPercentController,
            label: 'Tip Percentage (%)',
            hint: 'Enter tip percentage',
            suffix: const Text(
              '%',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_tipCalculated) {
                setState(() {
                  _tipCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _tipPeopleController,
            label: 'Number of People',
            hint: 'Enter number of people',
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_tipCalculated) {
                setState(() {
                  _tipCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 24),
          
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: 'Calculate',
                  icon: Icons.calculate,
                  color: const Color(0xFF00f3ff),
                  onPressed: _calculateTip,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  label: 'Clear',
                  icon: Icons.clear,
                  color: const Color(0xFFf44336),
                  onPressed: _clearTip,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          if (_showResult && _tipCalculated)
            FadeTransition(
              opacity: _resultAnimation,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromRGBO(0, 243, 255, 0.1),
                      const Color.fromRGBO(188, 19, 254, 0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color.fromRGBO(0, 243, 255, 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 243, 255, 0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Calculation Results',
                      style: TextStyle(
                        color: Color(0xFF00f3ff),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildResultRow(
                      'Tip Amount',
                      _formatCurrency(_tipAmount),
                      const Color(0xFFbc13fe),
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Total Amount',
                      _formatCurrency(_tipTotal),
                      const Color(0xFF00f3ff),
                      isTotal: true,
                    ),
                    const SizedBox(height: 12),
                    _buildResultRow(
                      'Per Person',
                      _formatCurrency(_tipPerPerson),
                      const Color(0xFF00ff88),
                    ),
                    const SizedBox(height: 16),
                    _buildShareButton(_shareTip),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==================== Split Calculator UI ====================
  
  Widget _buildSplitCalculator() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputField(
            controller: _splitTotalController,
            label: 'Total Amount',
            hint: 'Enter total amount',
            prefix: const Text(
              '₹',
              style: TextStyle(
                color: Color(0xFF00f3ff),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (_) {
              if (_splitCalculated) {
                setState(() {
                  _splitCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _splitPeopleController,
            label: 'Number of People',
            hint: 'Enter number of people',
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_splitCalculated) {
                setState(() {
                  _splitCalculated = false;
                  _showResult = false;
                });
              }
            },
          ),
          const SizedBox(height: 24),
          
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: 'Calculate',
                  icon: Icons.calculate,
                  color: const Color(0xFF00f3ff),
                  onPressed: _calculateSplit,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  label: 'Clear',
                  icon: Icons.clear,
                  color: const Color(0xFFf44336),
                  onPressed: _clearSplit,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          if (_showResult && _splitCalculated)
            FadeTransition(
              opacity: _resultAnimation,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromRGBO(0, 243, 255, 0.1),
                      const Color.fromRGBO(188, 19, 254, 0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color.fromRGBO(0, 243, 255, 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromRGBO(0, 243, 255, 0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Calculation Results',
                      style: TextStyle(
                        color: Color(0xFF00f3ff),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildResultRow(
                      'Per Person',
                      _formatCurrency(_splitAmountPerPerson),
                      const Color(0xFF00f3ff),
                      isTotal: true,
                    ),
                    const SizedBox(height: 16),
                    _buildShareButton(_shareSplit),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==================== Shared UI Components ====================
  
  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    Text? prefix,
    Text? suffix,
    TextInputType? keyboardType,
    required Function(String) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color.fromRGBO(26, 26, 46, 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color.fromRGBO(0, 243, 255, 0.2),
          width: 1,
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType ?? const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(
          color: Color(0xFF00f3ff),
          fontSize: 18,
          fontWeight: FontWeight.w400,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          hintText: hint,
          hintStyle: const TextStyle(
            color: Colors.white38,
            fontSize: 14,
          ),
          prefixIcon: prefix != null
              ? Padding(
                  padding: const EdgeInsets.only(left: 16, right: 8),
                  child: prefix,
                )
              : null,
          suffixIcon: suffix != null
              ? Padding(
                  padding: const EdgeInsets.only(left: 8, right: 16),
                  child: suffix,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withAlpha((255 * 0.15).round()),
              color.withAlpha((255 * 0.08).round()),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withAlpha((255 * 0.4).round()),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withAlpha((255 * 0.25).round()),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultRow(String label, String value, Color valueColor, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        NeonPulseAnimation(
          neonColor: valueColor,
          glowIntensity: 0.5,
          child: Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: isTotal ? 22 : 18,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShareButton(VoidCallback onPressed) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(46, 125, 50, 0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color.fromRGBO(46, 125, 50, 0.4),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.share,
              color: Color(0xFF00ff88),
              size: 18,
            ),
            SizedBox(width: 8),
            Text(
              'Share Result',
              style: TextStyle(
                color: Color(0xFF00ff88),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}