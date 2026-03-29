String formatResult(double result) {
  if (result == result.toInt()) {
    return result.toInt().toString();
  }
  String resultStr = result.toStringAsFixed(10);
  resultStr = resultStr.replaceAll(RegExp(r'0+$'), '');
  if (resultStr.endsWith('.')) {
    resultStr = resultStr.substring(0, resultStr.length - 1);
  }
  return resultStr;
}
