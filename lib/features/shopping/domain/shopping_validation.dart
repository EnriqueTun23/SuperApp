double? parseShoppingNumber(String value) {
  final normalized = value.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(normalized)) return null;
  final number = double.tryParse(normalized);
  return number != null && number.isFinite ? number : null;
}

void validateItem(
  double quantity,
  String unit,
  double price, {
  bool purchased = false,
}) {
  if (!quantity.isFinite || quantity <= 0 || unit.trim().isEmpty) {
    throw ArgumentError('Revisa la cantidad y la unidad.');
  }
  if (!price.isFinite || price < 0 || (purchased && price <= 0)) {
    throw ArgumentError('Revisa el precio.');
  }
}

void validateTotal(double total) {
  if (!total.isFinite || total < 0) {
    throw ArgumentError('Revisa el total de la compra.');
  }
}
