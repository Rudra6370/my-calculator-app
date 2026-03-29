import 'dart:convert';
import 'package:http/http.dart' as http;

class CurrencyService {
  // Using Free ExchangeRate API as specified: https://open.er-api.com/v6/latest/USD
  static const String _baseUrl = 'https://open.er-api.com/v6/latest';
  
  // Fallback rates in case API fails
  static const Map<String, double> _fallbackRates = {
    'USD': 1.0,
    'EUR': 0.92,
    'GBP': 0.79,
    'JPY': 110.5,
    'INR': 74.5,
    'AUD': 1.33,
    'CAD': 1.25,
    'AED': 3.67,
  };

  /// Fetch live exchange rates for a base currency (default USD)
  Future<Map<String, double>> getExchangeRates({String baseCurrency = 'USD'}) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/$baseCurrency'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rates = data['rates'] as Map<String, dynamic>;
        
        // Convert to Map<String, double>
        Map<String, double> exchangeRates = {};
        rates.forEach((key, value) {
          exchangeRates[key] = value.toDouble();
        });
        
        // Ensure base currency is included
        if (!exchangeRates.containsKey(baseCurrency)) {
          exchangeRates[baseCurrency] = 1.0;
        }
        
        return exchangeRates;
      } else {
        throw Exception('Failed to fetch exchange rates: ${response.statusCode}');
      }
    } catch (e) {
      // Return fallback rates if API fails
      // print('Currency API error: $e'); // Removed for production
      return _fallbackRates;
    }
  }

  /// Convert amount from one currency to another using live rates
  Future<double> convert({
    required double amount,
    required String fromCurrency,
    required String toCurrency,
  }) async {
    try {
      final rates = await getExchangeRates(baseCurrency: fromCurrency);
      
      if (rates.containsKey(toCurrency)) {
        return amount * rates[toCurrency]!;
      } else {
        throw Exception('Currency not supported: $toCurrency');
      }
    } catch (e) {
      // Fallback to static conversion
      // print('Currency conversion error: $e'); // Removed for production
      if (_fallbackRates.containsKey(fromCurrency) && _fallbackRates.containsKey(toCurrency)) {
        double fromRate = _fallbackRates[fromCurrency]!;
        double toRate = _fallbackRates[toCurrency]!;
        // Convert to USD first, then to target currency
        double amountInUSD = amount / fromRate;
        return amountInUSD * toRate;
      }
      rethrow;
    }
  }

  /// Get all supported currencies
  List<String> getSupportedCurrencies() {
    return _fallbackRates.keys.toList()..sort();
  }

  /// Get currency symbol for display
  static String getCurrencySymbol(String currencyCode) {
    const symbols = {
      'USD': '\$',
      'EUR': '€',
      'GBP': '£',
      'JPY': '¥',
      'INR': '₹',
      'AUD': 'A\$',
      'CAD': 'C\$',
      'CHF': 'CHF',
      'CNY': '¥',
      'AED': 'د.إ',
    };
    return symbols[currencyCode] ?? currencyCode;
  }
}