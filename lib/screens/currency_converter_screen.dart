import 'package:flutter/material.dart';
import '../services/currency_service.dart';
import '../services/sharing_service.dart';
import '../widgets/neon_pulse_animation.dart';
import '../widgets/neon_rotating_animation.dart';

class CurrencyConverterScreen extends StatefulWidget {
  const CurrencyConverterScreen({super.key});

  @override
  State<CurrencyConverterScreen> createState() => _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState extends State<CurrencyConverterScreen> {
  final TextEditingController _amountController = TextEditingController();
  final CurrencyService _currencyService = CurrencyService();
  final SharingService _sharingService = SharingService();
  
  String _fromCurrency = 'USD';
  String _toCurrency = 'INR';
  String _result = '0.00';
  bool _isLoading = false;
  bool _isOffline = false;
  String? _error;
  
  // Dynamic list of currencies from API
  List<String> _availableCurrencies = ['USD', 'INR', 'EUR', 'GBP', 'JPY', 'CAD', 'AUD', 'AED'];
  
  Map<String, double> _exchangeRates = {};
  DateTime? _lastUpdate;

  @override
  void initState() {
    super.initState();
    _fetchRates();
  }

  Future<void> _fetchRates() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _isOffline = false;
    });

    try {
      final rates = await _currencyService.getExchangeRates(baseCurrency: _fromCurrency);
      setState(() {
        _exchangeRates = rates;
        _isLoading = false;
        _lastUpdate = DateTime.now();
        // Update available currencies from the API response
        _availableCurrencies = rates.keys.toList()..sort();
        // Ensure from/to currencies are still valid
        if (!_availableCurrencies.contains(_fromCurrency)) {
          _fromCurrency = 'USD';
        }
        if (!_availableCurrencies.contains(_toCurrency)) {
          _toCurrency = 'INR';
        }
      });
      // Perform initial conversion if there's input
      if (_amountController.text.isNotEmpty) {
        _convert();
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Network Error: Check API Permissions';
      });
    }
  }

  void _convert() {
    final inputValue = double.tryParse(_amountController.text) ?? 0.0;
    
    if (_exchangeRates.isEmpty) {
      setState(() {
        _result = '0.00';
        _isOffline = true;
      });
      return;
    }

    try {
      // Formula: Converted Amount = (Input Amount / Rate of 'From') * Rate of 'To'
      // Since rates are relative to base (USD), we need to convert properly
      double result = 0.0;
      
      if (_fromCurrency == 'USD') {
        // Direct conversion: amount * rate of target
        result = inputValue * (_exchangeRates[_toCurrency] ?? 1.0);
      } else {
        // Convert fromCurrency to USD first, then to target
        double amountInUSD = inputValue / (_exchangeRates[_fromCurrency] ?? 1.0);
        result = amountInUSD * (_exchangeRates[_toCurrency] ?? 1.0);
      }
      
      // Format result with proper decimal places
      String formattedResult;
      if (result == result.toInt()) {
        formattedResult = result.toInt().toString();
      } else {
        // Show up to 2 decimal places for most currencies, but more for JPY
        if (_toCurrency == 'JPY') {
          formattedResult = result.toStringAsFixed(0);
        } else {
          formattedResult = result.toStringAsFixed(2);
        }
      }
      
      setState(() {
        _result = formattedResult;
        _isOffline = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Conversion error';
      });
    }
  }

  Future<void> _refreshRates() async {
    await _fetchRates();
  }

  Future<void> _shareConversion() async {
    if (_amountController.text.isEmpty) {
      _showSnackBar('No conversion to share', const Color(0xFFf44336));
      return;
    }

    final amount = double.tryParse(_amountController.text) ?? 0.0;
    final rate = _exchangeRates.containsKey(_toCurrency) && _fromCurrency == 'USD'
        ? _exchangeRates[_toCurrency]?.toStringAsFixed(4)
        : null;

    await _sharingService.shareResult(
      context: context,
      title: 'Currency Conversion',
      content: _sharingService.formatCurrencyResult(
        amount: amount,
        fromCurrency: _fromCurrency,
        toCurrency: _toCurrency,
        result: _result,
        rate: rate,
      ),
      subject: 'Currency Conversion Result',
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000), // Midnight Black
      appBar: AppBar(
        title: const Text(
          'Live Currency Converter',
          style: TextStyle(
            color: Color(0xFF00f3ff),
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFF000000),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Color(0xFF00f3ff),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.share,
              color: Color(0xFF00ff88),
            ),
            onPressed: _shareConversion,
            tooltip: 'Share conversion',
          ),
          IconButton(
            icon: _isLoading
                ? NeonRotatingAnimation(
                    neonColor: const Color(0xFFbc13fe),
                    child: const Icon(
                      Icons.autorenew,
                      color: Color(0xFFbc13fe),
                      size: 24,
                    ),
                  )
                : const Icon(
                    Icons.refresh,
                    color: Color(0xFF00f3ff),
                  ),
            onPressed: _isLoading ? null : _refreshRates,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF000000), // Pure Black
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              
              // Input Amount - Glassmorphism style with Neon Purple border
              Container(
                decoration: BoxDecoration(
                  color: const Color.fromRGBO(26, 26, 46, 0.4), // Semi-transparent
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFbc13fe), // Neon Purple
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFbc13fe).withAlpha((255 * 0.2).round()),
                      blurRadius: 15,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: TextField(
                  controller: _amountController,
                  onChanged: (value) => _convert(),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w300,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Enter amount',
                    hintStyle: TextStyle(
                      color: Colors.white38,
                      fontSize: 24,
                    ),
                    prefixText: '  ',
                    suffixText: _fromCurrency,
                    suffixStyle: const TextStyle(
                      color: Color(0xFF00f3ff),
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                  ),
                  textAlign: TextAlign.left,
                ),
              ),
              
              const SizedBox(height: 30),
              
              // Currency Pickers Row
              Row(
                children: [
                  // From Currency Dropdown
                  Expanded(
                    child: _buildCurrencyDropdown(
                      value: _fromCurrency,
                      onChanged: (value) {
                        setState(() {
                          _fromCurrency = value!;
                          if (_exchangeRates.isNotEmpty) {
                            _fetchRates(); // Refetch rates with new base currency
                          }
                        });
                      },
                    ),
                  ),
                  
                  const SizedBox(width: 16),
                  
                  // Swap Button
                  Container(
                    decoration: BoxDecoration(
                      color: const Color.fromRGBO(0, 243, 255, 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF00f3ff).withAlpha((255 * 0.4).round()),
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.swap_horiz,
                        color: Color(0xFF00f3ff),
                        size: 28,
                      ),
                      onPressed: () {
                        setState(() {
                          final temp = _fromCurrency;
                          _fromCurrency = _toCurrency;
                          _toCurrency = temp;
                          _fetchRates(); // Refetch with new base
                        });
                      },
                    ),
                  ),
                  
                  const SizedBox(width: 16),
                  
                  // To Currency Dropdown
                  Expanded(
                    child: _buildCurrencyDropdown(
                      value: _toCurrency,
                      onChanged: (value) {
                        setState(() {
                          _toCurrency = value!;
                          _convert();
                        });
                      },
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 40),
              
              // Result Display - Large, centered with heavy Neon Cyan glow
              if (_isLoading)
                const SizedBox(
                  height: 80,
                  child: Center(
                    child: NeonRotatingAnimation(
                      neonColor: Color(0xFF00f3ff),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00f3ff)),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    NeonPulseAnimation(
                      neonColor: const Color(0xFF00f3ff),
                      glowIntensity: 0.8,
                      child: Text(
                        _result,
                        style: const TextStyle(
                          color: Color(0xFF00f3ff),
                          fontSize: 56,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 2,
                          shadows: [
                            Shadow(
                              color: Color(0xFF00f3ff),
                              blurRadius: 20,
                            ),
                            Shadow(
                              color: Color(0xFF00f3ff),
                              blurRadius: 40,
                            ),
                            Shadow(
                              color: Color(0xFF00f3ff),
                              blurRadius: 60,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _toCurrency,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              
              const SizedBox(height: 20),
              
              // Offline Warning
              if (_isOffline)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color.fromRGBO(255, 193, 7, 0.1), // Dim yellow
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFFFC107).withAlpha((255 * 0.3).round()),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.wifi_off,
                        color: Color(0xFFFFC107),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      NeonPulseAnimation(
                        neonColor: const Color(0xFFFFC107),
                        glowIntensity: 0.4,
                        child: const Text(
                          'Working Offline - Rates may be old',
                          style: TextStyle(
                            color: Color(0xFFFFC107),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              
              // Error message
              if (_error != null && _error!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: NeonPulseAnimation(
                    neonColor: const Color(0xFFf44336),
                    glowIntensity: 0.4,
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFFf44336),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              
              const Spacer(),
              
              // Last update info
              if (_lastUpdate != null && !_isOffline)
                Text(
                  'Last updated: ${_lastUpdate!.hour.toString().padLeft(2, '0')}:${_lastUpdate!.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Colors.white30,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrencyDropdown({
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(26, 26, 46, 0.4), // Semi-transparent
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFbc13fe), // Neon Purple
          width: 1,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF1a1a2e),
          icon: const Icon(
            Icons.arrow_drop_down,
            color: Color(0xFFbc13fe),
          ),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          items: _availableCurrencies
              .map((currency) => DropdownMenuItem(
                    value: currency,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          currency,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _getCurrencySymbol(currency),
                          style: const TextStyle(
                            color: Color(0xFF00f3ff),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  String _getCurrencySymbol(String currencyCode) {
    const symbols = {
      'USD': '\$',
      'EUR': '€',
      'GBP': '£',
      'JPY': '¥',
      'INR': '₹',
      'AUD': 'A\$',
      'CAD': 'C\$',
      'AED': 'د.إ',
      'CHF': 'CHF',
      'CNY': '¥',
    };
    return symbols[currencyCode] ?? currencyCode;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }
}