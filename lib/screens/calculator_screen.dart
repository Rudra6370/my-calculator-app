import 'dart:math';
import 'package:flutter/material.dart';
import '../utils.dart';
import '../services/ad_manager.dart';
import '../services/sharing_service.dart';
import '../widgets/neon_pulse_animation.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, this.onHistoryChanged});

  final Function(String)? onHistoryChanged;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with TickerProviderStateMixin {
  // Display state
  String _output = '';
  String _history = '';
  String _fullExpression = '';
  
  // Calculation state
  double _num1 = 0.0;
  double _num2 = 0.0;
  String _operation = '';
  bool _resetOutput = false;
  
  // History management
  final List<Map<String, String>> _calculationHistory = [];
  
  // Advanced functions panel state
  late AnimationController _advancedController;
  late Animation<double> _advancedAnimation;
  bool _showAdvanced = false;
  
  // History panel state
  late AnimationController _historyController;
  late Animation<double> _historyAnimation;
  bool _showHistory = false;

  // Flash state
  bool _isFlashing = false;
  
  // AdManager instance
  final AdManager _adManager = AdManager();
  
  // SharingService instance
  final SharingService _sharingService = SharingService();
  
  @override
  void initState() {
    super.initState();
    
    // Initialize ads
    _adManager.initialize();
    
    // Advanced panel animation
    _advancedController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _advancedAnimation = CurvedAnimation(
      parent: _advancedController,
      curve: Curves.easeInOutCubic,
    );
    
    // History panel animation
    _historyController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _historyAnimation = CurvedAnimation(
      parent: _historyController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _advancedController.dispose();
    _historyController.dispose();
    super.dispose();
  }

  void _buttonPressed(String buttonText) {
    if (buttonText == 'C') {
      _output = '';
      _history = '';
      _fullExpression = '';
      widget.onHistoryChanged?.call(_history);
      _num1 = 0.0;
      _num2 = 0.0;
      _operation = '';
      _resetOutput = false;
    } else if (buttonText == '⌫') {
      if (_output.isNotEmpty && _output.length > 1) {
        _output = _output.substring(0, _output.length - 1);
      } else {
        _output = '';
      }
    } else if (buttonText == '+' ||
        buttonText == '-' ||
        buttonText == '×' ||
        buttonText == '÷' ||
        buttonText == '%') {
      if (_output.isEmpty) return;
      final double? currentNum = double.tryParse(_output);
      if (currentNum == null) {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _operation = '';
        _resetOutput = false;
        _triggerFlash();
        return;
      }

      String formattedCurrent = _formatResult(currentNum);

      // Check if we need to calculate an intermediate result
      if (_operation.isNotEmpty && !_resetOutput) {
        // Calculate intermediate result
        double result = 0.0;
        switch (_operation) {
          case '+':
            result = _num1 + currentNum;
            break;
          case '-':
            result = _num1 - currentNum;
            break;
          case '×':
            result = _num1 * currentNum;
            break;
          case '÷':
            if (currentNum != 0) {
              result = _num1 / currentNum;
            } else {
              _output = 'Error';
              _history = '';
              _fullExpression = '';
              widget.onHistoryChanged?.call(_history);
              _operation = '';
              _resetOutput = false;
              _triggerFlash();
              return;
            }
            break;
          case '%':
            result = _num1 % currentNum;
            break;
        }
        _output = _formatResult(result);
        _num1 = result;
        
        // Save intermediate calculation to history
        _calculationHistory.insert(0, {
          'expression': _fullExpression + formattedCurrent,
          'result': _output,
        });
        if (_calculationHistory.length > 20) {
          _calculationHistory.removeLast();
        }
      }

      // Build/update _fullExpression
      if (_operation.isNotEmpty) {
        // We are in the middle of an expression
        _fullExpression += formattedCurrent + buttonText;
      } else {
        // Starting a new expression (or after equals)
        _fullExpression = formattedCurrent + buttonText;
        _num1 = currentNum;
      }

      _operation = buttonText;
      _resetOutput = true;
      _history = _fullExpression;
      widget.onHistoryChanged?.call(_history);
      _triggerFlash();
    } else if (buttonText == '=') {
      if (_output.isEmpty || _operation.isEmpty) return;
      final double? num2 = double.tryParse(_output);
      if (num2 == null) {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _operation = '';
        _resetOutput = false;
        _triggerFlash();
        return;
      }
      _num2 = num2;
      double result = 0.0;

      switch (_operation) {
        case '+':
          result = _num1 + _num2;
          break;
        case '-':
          result = _num1 - _num2;
          break;
        case '×':
          result = _num1 * _num2;
          break;
        case '÷':
          if (_num2 != 0) {
            result = _num1 / _num2;
          } else {
            _output = 'Error';
            _history = '';
            _fullExpression = '';
            widget.onHistoryChanged?.call(_history);
            _operation = '';
            _resetOutput = false;
            _triggerFlash();
            return;
          }
          break;
        case '%':
          result = _num1 % _num2;
          break;
      }

      // Build complete expression for display
      // _fullExpression already ends with the operator, so just append the current number
      String completeExpression = _fullExpression + _formatResult(_num2);
      String formattedResult = _formatResult(result);
      _output = formattedResult;
      _history = '$completeExpression =';
      widget.onHistoryChanged?.call(_history);
      
      // Save to history
      _calculationHistory.insert(0, {
        'expression': completeExpression,
        'result': formattedResult,
      });
      
      // Keep only last 20 calculations
      if (_calculationHistory.length > 20) {
        _calculationHistory.removeLast();
      }
      
      // Reset state
      _operation = '';
      _resetOutput = false;
      _fullExpression = formattedResult;
      _triggerFlash();
      
      // Track operation for interstitial ad
      _trackAdOperation();
    } else if (buttonText == '.') {
      if (_output.isEmpty) {
        _output = '0.';
      } else if (!_output.contains('.')) {
        _output = '$_output.';
      }
    } 
    // Advanced scientific functions
    else if (buttonText == 'π') {
      final String piValue = pi.toStringAsFixed(10);
      _output = piValue;
      _history = 'π = $piValue';
      _fullExpression = 'π';
      widget.onHistoryChanged?.call(_history);
      
      // Save to history
      _calculationHistory.insert(0, {
        'expression': 'π',
        'result': piValue,
      });
      if (_calculationHistory.length > 20) {
        _calculationHistory.removeLast();
      }
      
      _resetOutput = true;
      _trackAdOperation();
    } else if (buttonText == '√x') {
      if (_output.isEmpty) return;
      final double? current = double.tryParse(_output);
      if (current == null) {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _resetOutput = true;
        _triggerFlash();
        return;
      }
      if (current >= 0) {
        final double result = sqrt(current);
        final String formattedResult = _formatResult(result);
        _output = formattedResult;
        final String expression = '√${_formatResult(current)}';
        _history = '$expression = $formattedResult';
        _fullExpression = expression;
        widget.onHistoryChanged?.call(_history);
        
        // Save to history
        _calculationHistory.insert(0, {
          'expression': expression,
          'result': formattedResult,
        });
        if (_calculationHistory.length > 20) {
          _calculationHistory.removeLast();
        }
        
        _resetOutput = true;
        _triggerFlash();
        _trackAdOperation();
      } else {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _resetOutput = true;
        _triggerFlash();
      }
    } else if (buttonText == 'sin') {
      if (_output.isEmpty) return;
      final double? current = double.tryParse(_output);
      if (current == null) {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _resetOutput = true;
        _triggerFlash();
        return;
      }
      final double result = sin(current);
      final String formattedResult = _formatResult(result);
      _output = formattedResult;
      final String expression = 'sin(${_formatResult(current)})';
      _history = '$expression = $formattedResult';
      _fullExpression = expression;
      widget.onHistoryChanged?.call(_history);
      
      // Save to history
      _calculationHistory.insert(0, {
        'expression': expression,
        'result': formattedResult,
      });
      if (_calculationHistory.length > 20) {
        _calculationHistory.removeLast();
      }
      
      _resetOutput = true;
      _triggerFlash();
      _trackAdOperation();
    } else if (buttonText == 'cos') {
      if (_output.isEmpty) return;
      final double? current = double.tryParse(_output);
      if (current == null) {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _resetOutput = true;
        _triggerFlash();
        return;
      }
      final double result = cos(current);
      final String formattedResult = _formatResult(result);
      _output = formattedResult;
      final String expression = 'cos(${_formatResult(current)})';
      _history = '$expression = $formattedResult';
      _fullExpression = expression;
      widget.onHistoryChanged?.call(_history);
      
      // Save to history
      _calculationHistory.insert(0, {
        'expression': expression,
        'result': formattedResult,
      });
      if (_calculationHistory.length > 20) {
        _calculationHistory.removeLast();
      }
      
      _resetOutput = true;
      _triggerFlash();
      _trackAdOperation();
    } else if (buttonText == 'tan') {
      if (_output.isEmpty) return;
      final double? current = double.tryParse(_output);
      if (current == null) {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _resetOutput = true;
        _triggerFlash();
        return;
      }
      final double result = tan(current);
      final String formattedResult = _formatResult(result);
      _output = formattedResult;
      final String expression = 'tan(${_formatResult(current)})';
      _history = '$expression = $formattedResult';
      _fullExpression = expression;
      widget.onHistoryChanged?.call(_history);
      
      // Save to history
      _calculationHistory.insert(0, {
        'expression': expression,
        'result': formattedResult,
      });
      if (_calculationHistory.length > 20) {
        _calculationHistory.removeLast();
      }
      
      _resetOutput = true;
      _triggerFlash();
      _trackAdOperation();
    } else if (buttonText == 'log') {
      if (_output.isEmpty) return;
      final double? current = double.tryParse(_output);
      if (current == null) {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _resetOutput = true;
        _triggerFlash();
        return;
      }
      if (current > 0) {
        final double result = log(current) / log(10);
        final String formattedResult = _formatResult(result);
        _output = formattedResult;
        final String expression = 'log(${_formatResult(current)})';
        _history = '$expression = $formattedResult';
        _fullExpression = expression;
        widget.onHistoryChanged?.call(_history);
        
        // Save to history
        _calculationHistory.insert(0, {
          'expression': expression,
          'result': formattedResult,
        });
        if (_calculationHistory.length > 20) {
          _calculationHistory.removeLast();
        }
        
        _resetOutput = true;
        _triggerFlash();
        _trackAdOperation();
      } else {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _resetOutput = true;
        _triggerFlash();
      }
    } else if (buttonText == 'ln') {
      if (_output.isEmpty) return;
      final double? current = double.tryParse(_output);
      if (current == null) {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _resetOutput = true;
        _triggerFlash();
        return;
      }
      if (current > 0) {
        final double result = log(current);
        final String formattedResult = _formatResult(result);
        _output = formattedResult;
        final String expression = 'ln(${_formatResult(current)})';
        _history = '$expression = $formattedResult';
        _fullExpression = expression;
        widget.onHistoryChanged?.call(_history);
        
        // Save to history
        _calculationHistory.insert(0, {
          'expression': expression,
          'result': formattedResult,
        });
        if (_calculationHistory.length > 20) {
          _calculationHistory.removeLast();
        }
        
        _resetOutput = true;
        _triggerFlash();
        _trackAdOperation();
      } else {
        _output = 'Error';
        _history = '';
        _fullExpression = '';
        widget.onHistoryChanged?.call(_history);
        _resetOutput = true;
        _triggerFlash();
      }
    } else {
      if (_resetOutput || _output.isEmpty) {
        _output = buttonText;
        _resetOutput = false;
      } else {
        _output = _output + buttonText;
      }
    }

    setState(() {});
  }

  String _formatResult(double result) {
    return formatResult(result);
  }

  void _toggleAdvanced() {
    setState(() {
      _showAdvanced = !_showAdvanced;
      if (_showAdvanced) {
        _advancedController.forward();
      } else {
        _advancedController.reverse();
      }
    });
  }

  void _toggleHistory() {
    setState(() {
      _showHistory = !_showHistory;
      if (_showHistory) {
        _historyController.forward();
      } else {
        _historyController.reverse();
      }
    });
  }

  void _useHistoryResult(String expression, String result) {
    setState(() {
      _output = result;
      _history = '$expression =';
      _fullExpression = result;
      _operation = '';
      _resetOutput = true;
      _showHistory = false;
      _historyController.reverse();
    });
  }

  void _clearHistory() {
    setState(() {
      _calculationHistory.clear();
    });
  }

  void _triggerFlash() {
    if (_isFlashing) return;
    if (!mounted) return;
    setState(() {
      _isFlashing = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _isFlashing = false;
        });
      }
    });
  }

  Future<void> _trackAdOperation() async {
    await _adManager.trackOperation(context);
  }

  Future<void> _shareHistory() async {
    if (_calculationHistory.isEmpty) {
      _showSnackBar('No history to share', const Color(0xFFf44336));
      return;
    }
    
    final String content = _sharingService.formatCalculatorHistory(_calculationHistory);
    await _sharingService.shareResult(
      context: context,
      title: 'Calculation History',
      content: content,
      subject: 'CyberCalc History',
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
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF000000), // Pure Black
      ),
      child: Column(
        children: [
          
          // Main calculator content
          Expanded(
            child: Stack(
              children: [
                // Main calculator content
                Column(
                  children: [
                    // Top bar with buttons
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      child: Row(
                        children: [
                          // History toggle button
                          Expanded(
                            child: GestureDetector(
                              onTap: _toggleHistory,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: _showHistory 
                                      ? const Color.fromRGBO(0, 243, 255, 0.2)
                                      : const Color.fromRGBO(26, 26, 46, 0.5),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color.fromRGBO(0, 243, 255, 0.3),
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.history,
                                      color: const Color(0xFF00f3ff),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'History',
                                        style: TextStyle(
                                          color: const Color(0xFF00f3ff),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          
                          // Share button
                          Expanded(
                            child: GestureDetector(
                              onTap: _calculationHistory.isEmpty ? null : _shareHistory,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color.fromRGBO(46, 125, 50, 0.2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _calculationHistory.isEmpty
                                        ? const Color.fromRGBO(46, 125, 50, 0.1)
                                        : const Color.fromRGBO(46, 125, 50, 0.4),
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.share,
                                      color: _calculationHistory.isEmpty
                                          ? const Color.fromRGBO(46, 125, 50, 0.3)
                                          : const Color(0xFF00ff88),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Share',
                                        style: TextStyle(
                                          color: _calculationHistory.isEmpty
                                              ? const Color.fromRGBO(46, 125, 50, 0.3)
                                              : const Color(0xFF00ff88),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          
                          // Advanced functions toggle button
                          Expanded(
                            child: GestureDetector(
                              onTap: _toggleAdvanced,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: _showAdvanced 
                                      ? const Color.fromRGBO(188, 19, 254, 0.2)
                                      : const Color.fromRGBO(26, 26, 46, 0.5),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color.fromRGBO(188, 19, 254, 0.3),
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.functions,
                                      color: const Color(0xFFbc13fe),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Advanced',
                                        style: TextStyle(
                                          color: const Color(0xFFbc13fe),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // Display area
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _history,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 18,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            const SizedBox(height: 8),
                            NeonPulseAnimation(
                              neonColor: const Color(0xFF00f3ff),
                              glowIntensity: 0.5,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  _output.isEmpty ? '0' : _output,
                                  style: TextStyle(
                                    color: _isFlashing ? Colors.white : const Color(0xFF00f3ff),
                                    fontSize: 64,
                                    fontWeight: FontWeight.w200,
                                    letterSpacing: 2,
                                    shadows: [
                                      Shadow(
                                        color: _isFlashing ? Colors.white : const Color(0xFF00f3ff),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Basic calculator buttons
                    Expanded(
                      flex: 3,
                      child: SingleChildScrollView(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          child: GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 4,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            children: [
                              _buildButton('C', const Color(0xFFf44336), true),
                              _buildButton('⌫', const Color(0xFFf44336), true),
                              _buildButton('%', const Color(0xFFbc13fe), false),
                              _buildButton('÷', const Color(0xFFbc13fe), false),

                              _buildNumberButton('7'),
                              _buildNumberButton('8'),
                              _buildNumberButton('9'),
                              _buildButton('×', const Color(0xFFbc13fe), false),

                              _buildNumberButton('4'),
                              _buildNumberButton('5'),
                              _buildNumberButton('6'),
                              _buildButton('-', const Color(0xFFbc13fe), false),

                              _buildNumberButton('1'),
                              _buildNumberButton('2'),
                              _buildNumberButton('3'),
                              _buildButton('+', const Color(0xFFbc13fe), false),

                              _buildNumberButton('0'),
                              _buildNumberButton('.'),
                              _buildButton('=', const Color(0xFF00f3ff), false),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                
                // Advanced Functions Panel (Slides up from bottom)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 1),
                      end: Offset.zero,
                    ).animate(_advancedAnimation),
                    child: Container(
                      height: 120,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFF0a0a1a),
                            const Color.fromRGBO(26, 10, 46, 0.95),
                          ],
                        ),
                        border: Border(
                          top: BorderSide(
                            color: const Color.fromRGBO(188, 19, 254, 0.4),
                            width: 1,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color.fromRGBO(188, 19, 254, 0.15),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Drag handle
                          Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: const Color.fromRGBO(188, 19, 254, 0.5),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          Expanded(
                            child: GridView.count(
                              crossAxisCount: 4,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              children: [
                                _buildScientificButton('π', const Color(0xFF00f3ff)),
                                _buildScientificButton('√x', const Color(0xFF00f3ff)),
                                _buildScientificButton('sin', const Color(0xFF00f3ff)),
                                _buildScientificButton('cos', const Color(0xFF00f3ff)),
                                _buildScientificButton('tan', const Color(0xFF00f3ff)),
                                _buildScientificButton('log', const Color(0xFF00f3ff)),
                                _buildScientificButton('ln', const Color(0xFF00f3ff)),
                                _buildScientificButton('𝑒', const Color(0xFF00f3ff)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                
                // History Panel (Slides down from top)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, -1),
                      end: Offset.zero,
                    ).animate(_historyAnimation),
                    child: Container(
                      height: MediaQuery.of(context).size.height * 0.5,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color.fromRGBO(10, 10, 26, 0.98),
                            const Color.fromRGBO(5, 5, 5, 0.95),
                          ],
                        ),
                        border: Border(
                          bottom: BorderSide(
                            color: const Color.fromRGBO(0, 243, 255, 0.4),
                            width: 1,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color.fromRGBO(0, 243, 255, 0.15),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Handle and header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Close button
                              GestureDetector(
                                onTap: _toggleHistory,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color.fromRGBO(244, 67, 54, 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color.fromRGBO(244, 67, 54, 0.4),
                                      width: 1,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    color: Color(0xFFf44336),
                                    size: 18,
                                  ),
                                ),
                              ),
                              // Drag handle
                              Center(
                                widthFactor: 1,
                                child: Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: const Color.fromRGBO(0, 243, 255, 0.5),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              Text(
                                'Calculation History',
                                style: TextStyle(
                                  color: const Color(0xFF00f3ff),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1,
                                ),
                              ),
                              // Clear button
                              GestureDetector(
                                onTap: _clearHistory,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color.fromRGBO(244, 67, 54, 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color.fromRGBO(244, 67, 54, 0.4),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    'Clear',
                                    style: TextStyle(
                                      color: const Color(0xFFf44336),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // History list
                          Expanded(
                            child: _calculationHistory.isEmpty
                                ? const SizedBox.shrink()
                                : ListView.builder(
                                    itemCount: _calculationHistory.length,
                                    itemBuilder: (context, index) {
                                      final item = _calculationHistory[index];
                                      return GestureDetector(
                                        onTap: () => _useHistoryResult(item['expression']!, item['result']!),
                                        child: Container(
                                          margin: const EdgeInsets.only(bottom: 8),
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: const Color.fromRGBO(26, 26, 46, 0.6),
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: const Color.fromRGBO(0, 243, 255, 0.2),
                                              width: 1,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${item['expression']!} =',
                                                  style: const TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w400,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                item['result']!,
                                                style: const TextStyle(
                                                  color: Color(0xFF00f3ff),
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Banner Ad
          _adManager.getBannerAdWidget(),
        ],
      ),
    );
  }

  Widget _buildButton(String text, Color color, bool isAccent) {
    return GestureDetector(
      onTap: () => _buttonPressed(text),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: color.withAlpha((255 * 0.15).round()),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withAlpha((255 * 0.3).round()),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withAlpha((255 * 0.2).round()),
              blurRadius: 8,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: isAccent ? FontWeight.w600 : FontWeight.w400,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumberButton(String text) {
    return GestureDetector(
      onTap: () => _buttonPressed(text),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: const Color(0xFF1a1a2e).withAlpha((255 * 0.25).round()),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF00f3ff).withAlpha((255 * 0.4).round()),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00f3ff).withAlpha((255 * 0.15).round()),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Center(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF00f3ff),
              fontSize: 28,
              fontWeight: FontWeight.w500,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScientificButton(String text, Color color) {
    return GestureDetector(
      onTap: () => _buttonPressed(text),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: color.withAlpha((255 * 0.12).round()),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withAlpha((255 * 0.25).round()),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withAlpha((255 * 0.15).round()),
              blurRadius: 6,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}