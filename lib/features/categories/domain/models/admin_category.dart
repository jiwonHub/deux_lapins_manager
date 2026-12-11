class AdminCategory {
  const AdminCategory({
    required this.id,
    required this.code,
    required this.name,
    required this.sortOrder,
    required this.isActive,
    required this.productCount,
    required this.deletable,
  });

  final int id;
  final String code;
  final String name;
  final int sortOrder;
  final bool isActive;
  final int productCount;
  final bool deletable;
}

typedef AdminCategoryDraft = ({
String code,
String name,
int sortOrder,
bool isActive,
});