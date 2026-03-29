import 'package:flutter/material.dart';
import '../utils.dart';
import '../models/converter_category.dart';
import '../services/currency_service.dart';
import '../services/sharing_service.dart';
import '../widgets/neon_rotating_animation.dart';
import '../widgets/neon_pulse_animation.dart';

class ConverterDetailScreen extends StatefulWidget {
  final ConverterCategory category;

  const ConverterDetailScreen({
    super.key,
    required this.category,
  });

  @override
  State<ConverterDetailScreen> createState() => _ConverterDetailScreenState();
}

class _ConverterDetailScreenState extends State<ConverterDetailScreen> {
  final TextEditingController _inputController = TextEditingController();
  String _result = '0';
  late String _fromUnit;
  late String _toUnit;
  bool _isLoading = false;
  String? _error;
  Map<String, double> _exchangeRates = {};
  final CurrencyService _currencyService = CurrencyService();
  final SharingService _sharingService = SharingService();

  @override
  void initState() {
    super.initState();
    // Safely get from and to units, with fallback if list is empty
    final units = widget.category.units;
    if (units.isNotEmpty) {
      _fromUnit = units.first;
      _toUnit = units.isNotEmpty ? units.last : units.first;
    } else {
      _fromUnit = '';
      _toUnit = '';
    }
    
    // If it's a currency converter, fetch exchange rates
    if (widget.category.requiresApi && _fromUnit.isNotEmpty) {
      _fetchExchangeRates();
    }
  }

  Future<void> _fetchExchangeRates() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final rates = await _currencyService.getExchangeRates(baseCurrency: _fromUnit);
      setState(() {
        _exchangeRates = rates;
        _isLoading = false;
      });
      // Perform initial conversion if there's input
      if (_inputController.text.isNotEmpty) {
        _convert();
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Connection Error';
      });
    }
  }

  void _convert() {
    if (_inputController.text.isEmpty) {
      setState(() {
        _result = '0';
      });
      return;
    }

    double inputValue = double.tryParse(_inputController.text) ?? 0.0;

    if (widget.category.requiresSpecialConversion) {
      _specialConvert(inputValue);
    } else if (widget.category.requiresApi) {
      _apiConvert(inputValue);
    } else {
      double fromFactor = widget.category.conversionRates[_fromUnit]!;
      double toFactor = widget.category.conversionRates[_toUnit]!;
      double result = inputValue * fromFactor / toFactor;
      _result = _formatResult(result);
    }

    setState(() {});
  }

  void _specialConvert(double value) {
    double result = 0.0;
    final categoryName = widget.category.name;

    if (categoryName == 'Temp') {
      if (_fromUnit == _toUnit) {
        result = value;
      } else if (_fromUnit == 'Celsius' && _toUnit == 'Fahrenheit') {
        result = (value * 9 / 5) + 32;
      } else if (_fromUnit == 'Celsius' && _toUnit == 'Kelvin') {
        result = value + 273.15;
      } else if (_fromUnit == 'Celsius' && _toUnit == 'Rankine') {
        result = (value + 273.15) * 9 / 5;
      } else if (_fromUnit == 'Fahrenheit' && _toUnit == 'Celsius') {
        result = (value - 32) * 5 / 9;
      } else if (_fromUnit == 'Fahrenheit' && _toUnit == 'Kelvin') {
        result = (value - 32) * 5 / 9 + 273.15;
      } else if (_fromUnit == 'Fahrenheit' && _toUnit == 'Rankine') {
        result = value + 459.67;
      } else if (_fromUnit == 'Kelvin' && _toUnit == 'Celsius') {
        result = value - 273.15;
      } else if (_fromUnit == 'Kelvin' && _toUnit == 'Fahrenheit') {
        result = (value - 273.15) * 9 / 5 + 32;
      } else if (_fromUnit == 'Kelvin' && _toUnit == 'Rankine') {
        result = value * 9 / 5;
      } else if (_fromUnit == 'Rankine' && _toUnit == 'Celsius') {
        result = (value - 491.67) * 5 / 9;
      } else if (_fromUnit == 'Rankine' && _toUnit == 'Fahrenheit') {
        result = value - 459.67;
      } else if (_fromUnit == 'Rankine' && _toUnit == 'Kelvin') {
        result = value * 5 / 9;
      }
    } else if (categoryName == 'BMI') {
      if (_fromUnit == _toUnit) {
        result = value;
      } else if (_fromUnit == 'kg/m²' && _toUnit == 'lb/in²') {
        result = value * (0.453592 / (0.0254 * 0.0254));
      } else if (_fromUnit == 'lb/in²' && _toUnit == 'kg/m²') {
        result = value / (0.453592 / (0.0254 * 0.0254));
      } else if (_fromUnit == 'kg/m²' && _toUnit == 'kg/m² (Metric)') {
        result = value;
      } else if (_fromUnit == 'lb/in²' && _toUnit == 'lb/in² (Imperial)') {
        result = value;
      } else if (_fromUnit == 'kg/m² (Metric)' && _toUnit == 'kg/m²') {
        result = value;
      } else if (_fromUnit == 'lb/in² (Imperial)' && _toUnit == 'lb/in²') {
        result = value;
      } else if (_fromUnit == 'kg/m² (Metric)' && _toUnit == 'lb/in² (Imperial)') {
        result = value * (0.453592 / (0.0254 * 0.0254));
      } else if (_fromUnit == 'lb/in² (Imperial)' && _toUnit == 'kg/m² (Metric)') {
        result = value / (0.453592 / (0.0254 * 0.0254));
      }
    }

    _result = _formatResult(result);
  }

  Future<void> _apiConvert(double value) async {
    if (_exchangeRates.isEmpty) {
      setState(() {
        _result = '0';
        _error = 'Rates not loaded';
      });
      return;
    }

    try {
      // Convert using exchange rates
      // If fromUnit is the base (usually USD), multiply by rate
      // Otherwise, convert to base first then to target
      double baseValue = value;
      
      // If fromUnit is not the base (USD), convert to base first
      if (_fromUnit != 'USD' && _exchangeRates.containsKey(_fromUnit)) {
        baseValue = value / _exchangeRates[_fromUnit]!;
      }
      
      // Convert from base to target
      if (_exchangeRates.containsKey(_toUnit)) {
        double result = baseValue * _exchangeRates[_toUnit]!;
        _result = _formatResult(result);
        _error = null;
      } else {
        _error = 'Currency not available';
      }
    } catch (e) {
      _error = 'Conversion error';
    }
  }

  String _formatResult(double result) {
    return formatResult(result);
  }

  Future<void> _refreshRates() async {
    await _fetchExchangeRates();
  }

  Future<void> _shareConversion() async {
    if (_inputController.text.isEmpty) {
      _showSnackBar('No conversion to share', const Color(0xFFf44336));
      return;
    }

    await _sharingService.shareResult(
      context: context,
      title: widget.category.name,
      content: _sharingService.formatConverterResult(
        converterName: widget.category.name,
        inputValue: _inputController.text,
        outputValue: _result,
        fromUnit: _fromUnit,
        toUnit: _toUnit,
      ),
      subject: '${widget.category.name} Conversion',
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
      backgroundColor: const Color(0xFF000000), // Pure Black
      appBar: AppBar(
        title: Text(
          widget.category.name,
          style: const TextStyle(
            color: Color(0xFF00f3ff),
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFF000000), // Pure Black
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Color(0xFF00f3ff),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: widget.category.requiresApi
            ? [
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
              ]
            : [
                IconButton(
                  icon: const Icon(
                    Icons.share,
                    color: Color(0xFF00ff88),
                  ),
                  onPressed: _shareConversion,
                  tooltip: 'Share conversion',
                ),
              ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF000000), // Pure Black
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              // Conversion card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: widget.category.color.withAlpha((255 * 0.1).round()),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: widget.category.color.withAlpha((255 * 0.3).round()),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.category.color.withAlpha((255 * 0.15).round()),
                      blurRadius: 20,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Input field
                    TextField(
                      controller: _inputController,
                      onChanged: (value) => _convert(),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: TextStyle(
                        color: widget.category.color,
                        fontSize: 32,
                        fontWeight: FontWeight.w300,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Enter value',
                        hintStyle: TextStyle(
                          color: Colors.white30,
                          fontSize: 24,
                        ),
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const Divider(
                      color: Color(0xFF00f3ff),
                      thickness: 1,
                      height: 40,
                    ),

                    // Result display
                    if (_isLoading)
                      const SizedBox(
                        height: 50,
                        child: Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00f3ff)),
                          ),
                        ),
                      )
                    else
                      Column(
                        children: [
                          NeonPulseAnimation(
                            neonColor: const Color(0xFF00f3ff),
                            glowIntensity: 0.5,
                            child: Text(
                              _result,
                              style: const TextStyle(
                                color: Color(0xFF00f3ff),
                                fontSize: 36,
                                fontWeight: FontWeight.w300,
                                letterSpacing: 2,
                                shadows: [
                                  Shadow(
                                    color: Color(0xFF00f3ff),
                                    blurRadius: 15,
                                  ),
                                  Shadow(
                                    color: Color(0xFF00f3ff),
                                    blurRadius: 25,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_error != null)
                            NeonPulseAnimation(
                              neonColor: const Color(0xFFf44336),
                              glowIntensity: 0.4,
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: Color(0xFFf44336),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  shadows: [
                                    Shadow(
                                      color: Color(0xFFf44336),
                                      blurRadius: 10,
                                    ),
                                    Shadow(
                                      color: Color(0xFFf44336),
                                      blurRadius: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Text(
                      _toUnit,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Unit selectors
              Row(
                children: [
                  // From unit
                  Expanded(
                    child: _buildUnitDropdown(
                      value: _fromUnit,
                      onChanged: (value) {
                        setState(() {
                          _fromUnit = value!;
                          if (widget.category.requiresApi) {
                            // When from currency changes, we need to fetch new rates
                            _fetchExchangeRates();
                          } else {
                            _convert();
                          }
                        });
                      },
                    ),
                  ),

                  const SizedBox(
                    width: 16,
                    child: Icon(
                      Icons.arrow_forward,
                      color: Color(0xFF00f3ff),
                      size: 24,
                    ),
                  ),

                  // To unit
                  Expanded(
                    child: _buildUnitDropdown(
                      value: _toUnit,
                      onChanged: (value) {
                        setState(() {
                          _toUnit = value!;
                          _convert();
                        });
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnitDropdown({
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(26, 26, 46, 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.category.color.withAlpha((255 * 0.3).round()),
          width: 1,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF1a1a2e),
          icon: Icon(
            Icons.arrow_drop_down,
            color: widget.category.color,
          ),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          items: widget.category.units
              .map((unit) => DropdownMenuItem(
                    value: unit,
                    child: Text(
                      unit,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }
}