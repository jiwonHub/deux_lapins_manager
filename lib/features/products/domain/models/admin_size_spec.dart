class AdminSizeSpec {
  const AdminSizeSpec({
    required this.sizeName,
    required this.specName,
    required this.valueCm,
    required this.sortOrder,
  });

  final String sizeName;
  final String specName;
  final double valueCm;
  final int sortOrder;
}