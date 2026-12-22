import 'dart:convert';
import 'dart:typed_data';

import 'package:deux_lapins_manager/app/app_routes.dart';
import 'package:deux_lapins_manager/core/theme/admin_theme.dart';
import 'package:deux_lapins_manager/core/theme/admin_typography.dart';
import 'package:deux_lapins_manager/shared/utils/formatters.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_product_variant.dart';
import 'package:deux_lapins_manager/features/products/domain/models/admin_size_spec.dart';
import 'package:deux_lapins_manager/features/products/presentation/widgets/product_size_specs_section.dart';
import 'package:deux_lapins_manager/features/products/domain/repositories/admin_product_repository.dart';
import 'package:deux_lapins_manager/features/inventory/presentation/viewmodels/inventory_view_model.dart';
import 'package:deux_lapins_manager/features/products/presentation/viewmodels/product_variants_view_model.dart';
import 'package:deux_lapins_manager/features/products/presentation/viewmodels/products_view_model.dart';
import 'package:deux_lapins_manager/features/products/presentation/widgets/product_variants_section.dart';
import 'package:deux_lapins_manager/shared/widgets/admin_status_badges.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProductCreatePage extends ConsumerStatefulWidget {
  const ProductCreatePage({
    super.key,
    this.productId,
  });

  final String? productId;

  bool get editing => productId != null;

  @override
  ConsumerState<ProductCreatePage> createState() => _ProductCreatePageState();
}

class _ProductCreatePageState extends ConsumerState<ProductCreatePage> {
  static const _sizeOptions = ['XS', 'S', 'M', 'L', 'XL', 'FREE'];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _sku = TextEditingController();
  final _season = TextEditingController(text: 'AW26');
  final _price = TextEditingController();
  final _salePrice = TextEditingController();
  final _description = TextEditingController();

  int? _brandId;
  int? _categoryId;
  bool _isNew = false;
  String? _formError;
  final _material = TextEditingController();
  final _colors = TextEditingController();
  final _fit = TextEditingController();
  final _detail = TextEditingController();
  final _care = TextEditingController();

  final Set<String> _sizes = {'M'};
  final Map<String, int> _optionStock = {};

  Uint8List? _mainImageBytes;
  final List<Uint8List> _detailImages = [];

  AdminProductLine _line = AdminProductLine.classic;
  AdminProductStatus _status = AdminProductStatus.selling;
  bool _isBest = false;
  bool _isPremium = false;
  AdminProduct? _editingProduct;

  String? _createdProductId;

  List<AdminProductVariant> _draftVariants = [];

  List<AdminSizeSpec> _draftSizeSpecs = [];

  bool _draftSizeSpecsTouched = false;

  int _savedDraftVariantCount = 0;

  bool _saving = false;
  bool _loadingEditing = false;
  String? _editingError;

  @override
  void initState() {
    super.initState();

    for (final controller in [
      _name,
      _season,
      _price,
      _description,
      _material,
      _colors,
      _fit,
      _detail,
      _care,
    ]) {
      controller.addListener(_refresh);
    }

    if (widget.editing) {
      _loadingEditing = true;
      Future<void>.microtask(_loadEditingProduct);
    } else {
      final now = DateTime.now().millisecondsSinceEpoch.toString();
      _sku.text = 'DL-${now.substring(now.length - 7)}';

      ref.listenManual<AsyncValue<ProductLookups>>(
        productLookupsProvider,
            (previous, next) {
          if (!mounted) return;

          final lookups = next.asData?.value;

          if (lookups == null) return;

          final brandId = _brandId ??
              (lookups.brands.isEmpty
                  ? null
                  : lookups.brands.first.id);

          final categoryId = _categoryId ??
              (lookups.categories.isEmpty
                  ? null
                  : lookups.categories.first.id);

          if (_brandId == brandId &&
              _categoryId == categoryId) {
            return;
          }

          setState(() {
            _brandId = brandId;
            _categoryId = categoryId;
          });
        },
        fireImmediately: true,
      );
    }
  }

  Future<void> _loadEditingProduct() async {
    try {
      final product = await ref
          .read(productsViewModelProvider.notifier)
          .fetchById(widget.productId!);

      if (!mounted) return;

      if (product == null) {
        throw StateError('상품을 찾을 수 없습니다.');
      }

      _editingProduct = product;
        _name.text = product.name;
        _sku.text = product.sku;
        _season.text = product.season;
        _price.text = product.price.toString();
        _salePrice.text = product.salePrice?.toString() ?? '';
        _brandId = product.brandId;
        _categoryId = product.categoryId;
        _isNew = product.isNew;
        _description.text = product.description;
        _material.text = product.material;
        _colors.text = product.colors.join(', ');
        _fit.text = product.fit;
        _detail.text = product.detail;
        _care.text = product.care;
        _line = product.line;
        _status = product.status;
        _isBest = product.isBest;
        _isPremium = product.isPremium;
        _sizes
          ..clear()
          ..addAll(product.sizes);

        for (final item in product.inventory) {
          _optionStock[
          _stockKey(
            item.color,
            item.size,
          )
          ] = item.quantity;
        }

        if (product.mainImageBase64?.isNotEmpty == true) {
          try {
            _mainImageBytes = base64Decode(product.mainImageBase64!);
          } catch (_) {}
        }
      _detailImages.clear();

      for (final encoded in product.detailImageBase64) {
        try {
          _detailImages.add(base64Decode(encoded));
        } catch (_) {}
      }
    } catch (error) {
      if (!mounted) return;
      _editingError = '$error';
    } finally {
      if (mounted) {
        setState(() => _loadingEditing = false);
      }
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _season,
      _price,
      _description,
      _material,
      _colors,
      _fit,
      _detail,
      _care,
    ]) {
      controller.removeListener(_refresh);
    }
    _name.dispose();
    _sku.dispose();
    _season.dispose();
    _price.dispose();
    _salePrice.dispose();
    _description.dispose();
    _material.dispose();
    _colors.dispose();
    _fit.dispose();
    _detail.dispose();
    _care.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingEditing) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.editing && _editingProduct == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '상품을 불러오지 못했습니다: ${_editingError ?? '알 수 없는 오류'}',
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _editingError = null;
                  _loadingEditing = true;
                });
                _loadEditingProduct();
              },
              child: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumn = constraints.maxWidth >= 1120;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            twoColumn ? 32 : 22,
            32,
            twoColumn ? 32 : 22,
            72,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _pageHeader(context),
                const SizedBox(height: 30),
                Form(
                  key: _formKey,
                  child: twoColumn
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  _basicSection(),
                                  const SizedBox(height: 20),
                                  _mediaSection(),
                                  const SizedBox(height: 20),
                                  _detailSection(),
                                  const SizedBox(height: 20),
                                  _optionSection(),
                                  const SizedBox(height: 20),
                                  _sizeSpecsSection(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),
                            SizedBox(
                              width: 360,
                              child: Column(
                                children: [
                                  _publishSection(),
                                  const SizedBox(height: 20),
                                  _previewSection(),
                                  const SizedBox(height: 20),
                                  _actionSection(context),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            _basicSection(),
                            const SizedBox(height: 18),
                            _mediaSection(),
                            const SizedBox(height: 18),
                            _detailSection(),
                            const SizedBox(height: 18),
                            _optionSection(),
                            const SizedBox(height: 18),
                            _sizeSpecsSection(),
                            const SizedBox(height: 18),
                            _publishSection(),
                            const SizedBox(height: 18),
                            _previewSection(),
                            const SizedBox(height: 18),
                            _actionSection(context),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _pageHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '판매 관리 / 상품 등록',
                style: AdminTypography.label(
                  fontSize: 9,
                  letterSpacing: 1.7,
                  color: AdminTheme.muted,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                widget.editing ? '상품 수정' : '새 상품 등록',
                style: AdminTypography.serif(fontSize: 48, height: 0.95),
              ),
              const SizedBox(height: 9),
              Text(
                '상품 정보, 옵션, 이미지와 게시상태를 한 화면에서 관리합니다.',
                style: AdminTypography.body(
                  fontSize: 11.5,
                  color: AdminTheme.muted,
                ),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => context.go(AdminRoutePath.products),
          icon: const Icon(Icons.arrow_back, size: 14),
          label: const Text('목록으로'),
        ),
      ],
    );
  }

  Widget _basicSection() {
    final lookupState = ref.watch(productLookupsProvider);
    final lookups = lookupState.asData?.value;

    final lookupReady =
        lookups != null && !lookupState.isLoading;

    return _Section(
      index: '01',
      title: '기본 정보',
      description: '스토어에 노출될 상품의 기본 정보를 입력합니다.',
      child: Column(
        children: [
          _responsivePair(
            _lookupField(
              label: '브랜드',
              items: lookups?.brands ??
                  const <ProductLookupItem>[],
              selected: _brandId,
              ready: lookupReady,
              onChanged: (value) {
                setState(() => _brandId = value);
              },
            ),
            _lookupField(
              label: '카테고리',
              items: lookups?.categories ??
                  const <ProductLookupItem>[],
              selected: _categoryId,
              ready: lookupReady,
              onChanged: (value) {
                setState(() => _categoryId = value);
              },
            ),
          ),
          if (lookupState.hasError) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '브랜드 및 카테고리를 불러오지 못했습니다.',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: lookupState.isLoading
                      ? null
                      : () => ref.invalidate(
                    productLookupsProvider,
                  ),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          _responsivePair(
            _field(
              label: '상품명',
              required: true,
              child: TextFormField(
                controller: _name,
                decoration: const InputDecoration(
                  hintText: '예: 헤리티지 울 블루종',
                ),
                validator: _requiredValidator,
              ),
            ),
            _field(
              label: '상품코드',
              required: true,
              child: TextFormField(
                controller: _sku,
                decoration: const InputDecoration(hintText: 'DL-AW26-001'),
                validator: _requiredValidator,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _responsivePair(
            _field(
              label: '라인',
              required: true,
              child: Row(
                children: [
                  Expanded(
                    child: _ChoiceButton(
                      label: '클래식',
                      selected: _line == AdminProductLine.classic,
                      onTap: () =>
                          setState(() => _line = AdminProductLine.classic),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ChoiceButton(
                      label: '워크',
                      selected: _line == AdminProductLine.work,
                      onTap: () => setState(() => _line = AdminProductLine.work),
                    ),
                  ),
                ],
              ),
            ),
            _field(
              label: '시즌',
              child: TextFormField(
                controller: _season,
                decoration: const InputDecoration(hintText: 'AW26'),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _responsivePair(
            _field(
              label: '정가',
              required: true,
              suffix: '원',
              child: TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  hintText: '39000',
                ),
                validator: (value) {
                  final price = int.tryParse(value ?? '');

                  if (price == null || price < 0) {
                    return '올바른 정가를 입력해주세요.';
                  }

                  return null;
                },
              ),
            ),
            _field(
              label: '할인가',
              suffix: '원',
              description: '할인이 없으면 비워두세요.',
              child: TextFormField(
                controller: _salePrice,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  hintText: '선택 입력',
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';

                  if (text.isEmpty) return null;

                  final salePrice = int.tryParse(text);
                  final price = int.tryParse(_price.text);

                  if (salePrice == null ||
                      salePrice < 0 ||
                      price == null ||
                      salePrice >= price) {
                    return '할인가는 정가보다 작아야 합니다.';
                  }

                  return null;
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          _field(
            label: '상품 설명',
            child: TextFormField(
              controller: _description,
              maxLines: 5,
              maxLength: 800,
              decoration: const InputDecoration(
                hintText: '상품의 핵심 실루엣과 특징을 입력해주세요.',
              ),
            ),
          ),
          const SizedBox(height: 24),
          _field(
            label: '소재',
            child: TextFormField(
              controller: _material,
              decoration: const InputDecoration(
                hintText: '예: 울 90%, 나일론 10%',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _serverImage(
      String? url, {
        required String placeholder,
      }) {
    Widget emptyImage(String message) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.image_outlined,
              size: 25,
              color: AdminTheme.muted,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AdminTypography.body(
                fontSize: 11,
                color: AdminTheme.muted,
              ),
            ),
          ],
        ),
      );
    }

    if (url == null || url.isEmpty) {
      return emptyImage(placeholder);
    }

    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) =>
          emptyImage('이미지를 불러오지 못했습니다.'),
    );
  }

  Widget _mediaSection() {
    final product = _editingProduct;
    final detailImages =
        product?.detailImageUrls ?? const <String>[];

    return _Section(
      index: '02',
      title: '상품 이미지',
      description: '기존 등록 이미지를 확인합니다.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(
            label: '대표 이미지',
            child: Container(
              width: double.infinity,
              height: 250,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AdminTheme.surface,
                border: Border.all(color: AdminTheme.line),
              ),
              child: _serverImage(
                product?.mainImageUrl,
                placeholder: '등록된 대표 이미지 없음',
              ),
            ),
          ),
          const SizedBox(height: 22),
          _field(
            label: '상세 이미지',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OutlinedButton.icon(
                  onPressed: null,
                  icon: Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 16,
                  ),
                  label: Text('상세 이미지 추가'),
                ),
                if (detailImages.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: detailImages.map((url) {
                      return SizedBox(
                        width: 120,
                        child: AspectRatio(
                          aspectRatio: 0.78,
                          child: Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AdminTheme.line,
                              ),
                            ),
                            child: _serverImage(
                              url,
                              placeholder: '이미지 오류',
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Firebase Storage 활성화 이후 이미지 첨부 및 수정이 가능합니다. '
                '현재 저장 시 기존 이미지는 변경되지 않습니다.',
            style: TextStyle(
              fontSize: 12,
              color: AdminTheme.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailSection() {
    return _Section(
      index: '03',
      title: '상품 상세',
      description: '상품 상세 페이지에서 사용할 핏, 디테일, 관리 방법을 입력합니다.',
      child: Column(
        children: [
          _field(
            label: '핏',
            child: TextFormField(
              controller: _fit,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: '예: 여유 있는 핏 / 드롭 숄더',
              ),
            ),
          ),
          const SizedBox(height: 24),
          _field(
            label: '디테일',
            child: TextFormField(
              controller: _detail,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: '봉제, 여밈, 포켓 등 주요 디테일',
              ),
            ),
          ),
          const SizedBox(height: 24),
          _field(
            label: '관리 방법',
            child: TextFormField(
              controller: _care,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: '세탁 및 관리 방법',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _optionSection() {
    final productId = _editingProduct?.id;

    return _Section(
      index: '04',
      title: '옵션 및 재고',
      description: '컬러, 사이즈, 추가 금액 및 판매 옵션을 관리합니다.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (productId == null) ...[
            if (_savedDraftVariantCount > 0) ...[
              Text(
                '서버에 등록된 옵션: $_savedDraftVariantCount개',
                style: const TextStyle(
                  color: AdminTheme.success,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
            ],
            DraftProductVariantsSection(
              variants: _draftVariants,
              enabled: !_saving,
              onChanged: (variants) {
                if (!mounted || _saving) return;

                setState(() {
                  _draftVariants = variants;
                });
              },
            ),
          ] else ...[
            ProductVariantsSection(
              productId: productId,
              enabled: !_saving,
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () => context.go(
                AdminRoutePath.inventory,
              ),
              icon: const Icon(
                Icons.inventory_2_outlined,
                size: 17,
              ),
              label: const Text('재고 관리로 이동'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stockMatrix() {
    final colors = _parsedColors();
    final sizes = _sizes.toList();

    if (colors.isEmpty || sizes.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 24,
        ),
        decoration: BoxDecoration(
          color: AdminTheme.surface,
          border: Border.all(
            color: AdminTheme.line,
          ),
        ),
        child: Text(
          '컬러와 사이즈를 먼저 설정하면 재고 입력란이 생성됩니다.',
          style: AdminTypography.body(
            fontSize: 11.5,
            color: AdminTheme.muted,
          ),
        ),
      );
    }

    final totalStock = colors.fold<int>(
      0,
          (total, color) {
        return total +
            sizes.fold<int>(
              0,
                  (sum, size) {
                return sum + _stockValue(color, size);
              },
            );
      },
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(
          color: AdminTheme.line,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            color: AdminTheme.surface,
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    '컬러',
                    style: AdminTypography.label(
                      fontSize: 9,
                      letterSpacing: 1.2,
                      color: AdminTheme.muted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '사이즈',
                    style: AdminTypography.label(
                      fontSize: 9,
                      letterSpacing: 1.2,
                      color: AdminTheme.muted,
                    ),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: Text(
                    '재고',
                    textAlign: TextAlign.right,
                    style: AdminTypography.label(
                      fontSize: 9,
                      letterSpacing: 1.2,
                      color: AdminTheme.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...colors.expand(
                (color) => sizes.map(
                  (size) => _stockRow(
                color: color,
                size: size,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: AdminTheme.line,
                ),
              ),
            ),
            child: Row(
              children: [
                Text(
                  '총 재고',
                  style: AdminTypography.label(
                    fontSize: 9,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '$totalStock개',
                  style: AdminTypography.label(
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stockRow({
    required String color,
    required String size,
  }) {
    final key = _stockKey(
      color,
      size,
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 10,
      ),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(
            color: AdminTheme.line,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerLeft,
              child: ProductColorBadge(colorName: color),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              size,
              style: AdminTypography.body(
                fontSize: 11,
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: TextFormField(
              key: ValueKey(
                'stock-$key',
              ),
              initialValue: '${_stockValue(color, size)}',
              textAlign: TextAlign.right,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: const InputDecoration(
                hintText: '0',
                suffixText: '개',
              ),
              onChanged: (value) {
                _optionStock[key] =
                    int.tryParse(value) ?? 0;

                setState(() {});
              },
            ),
          ),
        ],
      ),
    );
  }

  String _stockKey(
      String color,
      String size,
      ) {
    return '$color::$size';
  }

  int _stockValue(
      String color,
      String size,
      ) {
    final key = _stockKey(
      color,
      size,
    );

    final current =
    _optionStock[key];

    if (current != null) {
      return current;
    }

    for (final item
    in _editingProduct?.inventory ??
        const <AdminInventoryItem>[]) {
      if (item.color == color &&
          item.size == size) {
        return item.quantity;
      }
    }

    return 0;
  }

  Widget _sizeSpecsSection() {
    final productId = _editingProduct?.id;

    return _Section(
      index: '04-1',
      title: '실측 사이즈표',
      description: '사이즈별 실제 측정값을 cm 단위로 등록합니다.',
      child: productId != null
          ? ProductSizeSpecsSection(
        productId: productId,
        enabled: !_saving,
      )
          : SizeSpecsPanel(
        specs: _draftSizeSpecs,
        availableSizes: _draftVariants
            .map((variant) => variant.sizeName)
            .toSet()
            .toList(),
        enabled: !_saving,
        draft: true,
        onSave: (specs) async {
          if (!mounted || _saving) {
            throw StateError(
              '현재 실측표를 수정할 수 없습니다.',
            );
          }

          setState(() {
            _draftSizeSpecs =
            List<AdminSizeSpec>.of(specs);

            _draftSizeSpecsTouched = true;
          });
        },
      ),
    );
  }

  Widget _publishSection() {
    return _Section(
      index: '05',
      title: '게시 설정',
      description: '상품의 판매 상태와 스토어 노출 구분을 설정합니다.',
      dense: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final status in AdminProductStatus.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ChoiceButton(
                label: status.label,
                selected: _status == status,
                onTap: () => setState(() => _status = status),
              ),
            ),
          const Divider(height: 28),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('NEW 상품'),
            subtitle: const Text('신규 상품으로 분류'),
            value: _isNew,
            onChanged: _saving
                ? null
                : (value) {
              setState(() => _isNew = value ?? false);
            },
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('BEST 상품'),
            subtitle: const Text('BEST 목록과 홈페이지 베스트셀러에 노출'),
            value: _isBest,
            onChanged: (value) {
              setState(() => _isBest = value ?? false);
            },
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('PREMIUM 상품'),
            subtitle: const Text('PREMIUM 상품 목록에 노출'),
            value: _isPremium,
            onChanged: (value) {
              setState(() => _isPremium = value ?? false);
            },
          ),
        ],
      ),
    );
  }

  Widget _previewSection() {
    final price = int.tryParse(_price.text) ?? 0;
    final name = _name.text.trim().isEmpty ? '상품명' : _name.text.trim();

    return _Section(
      index: '06',
      title: '미리보기',
      description: '실제 스토어 카드 기준 미리보기입니다.',
      dense: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 0.78,
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AdminTheme.soft,
                border: Border.all(color: AdminTheme.line),
              ),
              child: _serverImage(
                _editingProduct?.mainImageUrl,
                placeholder: '등록된 이미지 없음',
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Deux Lapins  /  ${_line.label}',
            style: AdminTypography.label(
              fontSize: 9,
              letterSpacing: 1.2,
              color: AdminTheme.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AdminTypography.serif(fontSize: 25, height: 1),
          ),
          const SizedBox(height: 8),
          Text(
            price == 0 ? '₩0' : formatWon(price),
            style: AdminTypography.body(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionSection(BuildContext context) {
    final state = ref.watch(productsViewModelProvider);
    final disabled =
        _saving || state.saving || state.loading;

    final published =
        _editingProduct?.publishStatus ==
            AdminPublishStatus.published;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminTheme.surface,
        border: Border.all(color: AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.editing) ...[
            Text(
              published
                  ? '현재 상태: 게시 중'
                  : '현재 상태: 임시저장',
              style: AdminTypography.label(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (_formError != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.05),
                border: Border.all(color: Colors.red),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                _formError!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          FilledButton(
            onPressed: disabled
                ? null
                : () => _submit(context),
            child: _saving
                ? const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.6,
                    color: AdminTheme.background,
                  ),
                ),
                SizedBox(width: 8),
                Text('처리 중...'),
              ],
            )
                : Text(
              widget.editing
                  ? '상품 정보 저장'
                  : _createdProductId != null
                  ? '남은 정보 저장'
                  : '상품 및 옵션 저장',
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: disabled ? null : _showFullPreview,
            child: const Text('미리보기'),
          ),
          if (widget.editing) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: disabled
                  ? null
                  : _changePublishStatus,
              child: Text(
                published ? '게시 중지' : '상품 게시',
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            widget.editing
                ? '상품 정보 저장은 기존 게시 상태를 유지합니다. '
                '게시 버튼은 이미 저장된 상품에 적용됩니다.'
                : '상품 정보, 옵션 및 실측표를 함께 저장합니다. '
                '저장 후 해당 상품의 수정 화면에서 계속 작업할 수 있습니다.',
            textAlign: TextAlign.center,
            style: AdminTypography.body(
              fontSize: 11,
              color: AdminTheme.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _responsivePair(Widget first, Widget second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 620) {
          return Column(
            children: [
              first,
              const SizedBox(height: 24),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 24),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  Widget _lookupField({
    required String label,
    required List<ProductLookupItem> items,
    required int? selected,
    required ValueChanged<int?> onChanged,
    required bool ready,
  }) {
    final options = List<ProductLookupItem>.of(items);

    if (selected != null &&
        !options.any((item) => item.id == selected)) {
      options.add(
        ProductLookupItem(
          id: selected,
          name: '기존 $label #$selected',
        ),
      );
    }

    final enabled =
        ready && !_saving && options.isNotEmpty;

    return _field(
      label: label,
      required: true,
      child: DropdownButtonFormField<int>(
        key: ValueKey((label, selected)),
        value: selected,
        isExpanded: true,
        isDense: true,
        menuMaxHeight: 320,
        itemHeight: 48,
        elevation: 4,
        dropdownColor: AdminTheme.surface,
        borderRadius: BorderRadius.circular(6),
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 21,
        ),
        iconEnabledColor: AdminTheme.text,
        iconDisabledColor: AdminTheme.muted,
        focusColor: Colors.transparent,
        style: AdminTypography.body(
          fontSize: 13,
          color: AdminTheme.text,
        ),
        decoration: InputDecoration(
          hintText: '$label 선택',
          filled: true,
          fillColor: AdminTheme.surface,
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(
              color: AdminTheme.line,
              width: 1,
            ),
          ),
        ),
        disabledHint: Text(
          ready && options.isEmpty
              ? '등록된 $label 없음'
              : '$label 선택',
          style: AdminTypography.body(
            fontSize: 13,
            color: AdminTheme.muted,
          ),
        ),
        selectedItemBuilder: (context) {
          return options.map((item) {
            return Align(
              alignment: Alignment.centerLeft,
              child: Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminTypography.body(
                  fontSize: 13,
                  color: AdminTheme.text,
                ),
              ),
            );
          }).toList();
        },
        items: options.map((item) {
          final isSelected = item.id == selected;

          return DropdownMenuItem<int>(
            value: item.id,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminTypography.body(
                      fontSize: 13,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
                if (isSelected)
                  const Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: AdminTheme.text,
                  )
                else
                  const SizedBox(width: 18),
              ],
            ),
          );
        }).toList(),
        onChanged: enabled ? onChanged : null,
        validator: (value) {
          if (!ready) {
            return '$label 정보를 확인해주세요.';
          }

          if (value == null) {
            return '$label 선택이 필요합니다.';
          }

          return null;
        },
      ),
    );
  }

  Widget _field({
    required String label,
    required Widget child,
    bool required = false,
    String? suffix,
    String? description,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label.toUpperCase(),
              style: AdminTypography.label(fontSize: 9, letterSpacing: 1.35),
            ),
            if (required) ...[
              const SizedBox(width: 5),
              Text(
                '*',
                style: AdminTypography.label(
                  fontSize: 9,
                  color: AdminTheme.danger,
                ),
              ),
            ],
            if (suffix != null) ...[
              const Spacer(),
              Text(
                suffix,
                style: AdminTypography.label(
                  fontSize: 9,
                  letterSpacing: 1.1,
                  color: AdminTheme.muted,
                ),
              ),
            ],
          ],
        ),
        if (description != null) ...[
          const SizedBox(height: 4),
          Text(
            description,
            style: AdminTypography.body(fontSize: 10.5, color: AdminTheme.muted),
          ),
        ],
        const SizedBox(height: 7),
        Theme(
          data: Theme.of(context).copyWith(
            inputDecorationTheme:
            Theme.of(context).inputDecorationTheme.copyWith(
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: AdminTheme.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: AdminTheme.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: AdminTheme.text),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: Colors.red),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: Colors.red),
              ),
            ),
          ),
          child: child,
        ),
      ],
    );
  }

  Widget _uploadPlaceholder(String text) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.add_photo_alternate_outlined, size: 25),
        const SizedBox(height: 12),
        Text(
          text,
          style: AdminTypography.label(
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '이미지 파일 / 10MB 이하',
          style: AdminTypography.label(
            fontSize: 9,
            color: AdminTheme.muted,
          ),
        ),
      ],
    );
  }

  Widget _blackLabel(String text) {
    return Container(
      color: AdminTheme.text,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Text(
        text,
        style: AdminTypography.label(
          fontSize: 9,
          color: AdminTheme.background,
        ),
      ),
    );
  }

  Future<Uint8List?> _readImage(PlatformFile file) async {
    final length = file.lengthSync() ?? await file.length();
    if (length == null || length > 10 * 1024 * 1024) return null;
    try {
      final bytes = await file.readAsBytes();
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickMainImage() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;
    final bytes = await _readImage(file);
    if (!mounted) return;
    if (bytes == null) {
      _message('10MB 이하의 이미지 파일을 선택해주세요.');
      return;
    }
    setState(() => _mainImageBytes = bytes);
  }

  Future<void> _pickDetailImages() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty || !mounted) return;
    final available = 8 - _detailImages.length;
    if (available <= 0) {
      _message('상세 이미지는 최대 8장까지 등록할 수 있습니다.');
      return;
    }
    final selected = <Uint8List>[];
    for (final file in files.take(available)) {
      final bytes = await _readImage(file);
      if (bytes != null) selected.add(bytes);
    }
    if (!mounted) return;
    if (selected.isEmpty) {
      _message('10MB 이하의 이미지 파일을 선택해주세요.');
      return;
    }
    setState(() => _detailImages.addAll(selected));
  }

  List<String> _parsedColors() {
    return _colors.text
        .split(',')
        .map((value) => value.trim().toUpperCase())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
  }

  List<AdminInventoryItem> _buildInventory(
      List<String> colors,
      ) {
    final inventory = <AdminInventoryItem>[];

    for (final color in colors) {
      for (final size in _sizes) {
        AdminInventoryItem? existing;

        for (final item
        in _editingProduct?.inventory ??
            const <AdminInventoryItem>[]) {
          if (item.color == color &&
              item.size == size) {
            existing = item;
            break;
          }
        }

        inventory.add(
          AdminInventoryItem(
            color: color,
            size: size,
            quantity: _stockValue(
              color,
              size,
            ),
            lowStockThreshold:
            existing?.lowStockThreshold ?? 3,
          ),
        );
      }
    }

    return inventory;
  }

  Future<void> _submit(BuildContext context) async {
    if (_saving) return;

    FocusManager.instance.primaryFocus?.unfocus();

    setState(() => _formError = null);

    if (_formKey.currentState?.validate() != true) {
      setState(() {
        _formError = '입력 항목을 다시 확인해주세요.';
      });
      return;
    }

    final lookups = ref.read(productLookupsProvider);

    if (lookups.isLoading ||
        lookups.hasError ||
        lookups.asData == null) {
      setState(() {
        _formError =
        '브랜드 및 카테고리 정보를 먼저 불러와주세요.';
      });
      return;
    }

    if (_brandId == null || _categoryId == null) {
      setState(() {
        _formError = '브랜드와 카테고리를 선택해주세요.';
      });
      return;
    }

    final name = _name.text.trim();
    final sku = _sku.text.trim();
    final season = _season.text.trim();
    final price = int.tryParse(_price.text.trim());
    final salePriceText = _salePrice.text.trim();

    final salePrice = salePriceText.isEmpty
        ? null
        : int.tryParse(salePriceText);

    if (name.length > 200 ||
        sku.length > 50 ||
        season.length > 20) {
      setState(() {
        _formError =
        '상품명은 200자, 상품코드는 50자, '
            '시즌은 20자 이하여야 합니다.';
      });
      return;
    }

    if (price == null || price < 0) {
      setState(() {
        _formError = '올바른 정가를 입력해주세요.';
      });
      return;
    }

    if (salePriceText.isNotEmpty &&
        (salePrice == null ||
            salePrice < 0 ||
            salePrice >= price)) {
      setState(() {
        _formError = '할인가는 정가보다 작아야 합니다.';
      });
      return;
    }

    final previous = _editingProduct;

    final product = AdminProduct(
      id: previous?.id ?? _createdProductId ?? '',
      name: name,
      sku: sku,
      brandId: _brandId,
      categoryId: _categoryId,
      line: _line,
      rawLine: previous?.rawLine,
      season: season,
      price: price,
      salePrice: salePrice,
      description: _description.text.trim(),
      material: _material.text.trim(),
      fit: _fit.text.trim(),
      detail: _detail.text.trim(),
      care: _care.text.trim(),
      status: _status,
      publishStatus:
      previous?.publishStatus ??
          AdminPublishStatus.draft,
      updatedAt: previous?.updatedAt ?? DateTime.now(),
      colors: previous?.colors ?? const <String>[],
      sizes: previous?.sizes ?? const <String>[],
      inventory:
      previous?.inventory ??
          const <AdminInventoryItem>[],
      isNew: _isNew,
      isBest: _isBest,
      isPremium: _isPremium,
      mainImageUrl: previous?.mainImageUrl,
      detailImageUrls:
      previous?.detailImageUrls ??
          const <String>[],
    );

    setState(() {
      _saving = true;
      _formError = null;
    });

    try {
      final vm = ref.read(productsViewModelProvider.notifier);

      final savedId = await vm.saveProduct(product);

      if (!mounted) return;

      if (!widget.editing) {
        setState(() {
          _createdProductId = savedId;
        });

        if (_draftVariants.isNotEmpty) {
          await vm.saveInitialVariants(
            productId: savedId,
            variants: List<AdminProductVariant>.of(
              _draftVariants,
            ),
            onSaved: (variant) {
              if (!mounted) return;

              setState(() {
                _draftVariants.remove(variant);
                _savedDraftVariantCount++;
              });
            },
          );
        }

        if (!mounted) return;

        if (_draftSizeSpecsTouched) {
          await vm.saveInitialSizeSpecs(
            productId: savedId,
            specs: List<AdminSizeSpec>.of(
              _draftSizeSpecs,
            ),
          );

          if (!mounted) return;

          setState(() {
            _draftSizeSpecsTouched = false;
          });
        }
      }

      if (!mounted) return;

      ref.invalidate(inventoryViewModelProvider);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.editing
                ? '상품 정보를 저장했습니다.'
                : '상품 및 옵션을 저장했습니다.',
          ),
        ),
      );

      if (widget.editing) {
        setState(() {
          _editingProduct = product;
        });
      } else {
        context.go(
          AdminRoutePath.productEdit(savedId),
        );
      }
    } catch (error) {
      if (!mounted) return;

      if (_createdProductId != null) {
        ref.invalidate(inventoryViewModelProvider);
      }

      setState(() {
        _formError = _createdProductId != null
            ? '상품 정보는 이미 저장되었습니다.\n'
            '등록 완료 옵션: $_savedDraftVariantCount개\n'
            '남은 옵션: ${_draftVariants.length}개\n'
            '실측표: ${_draftSizeSpecsTouched ? '저장 대기' : '추가 저장 없음'}\n'
            '저장 실패: $error\n'
            '다시 저장하면 남은 작업을 재시도합니다.'
            : '상품 저장 실패: $error';
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _changePublishStatus() async {
    final product = _editingProduct;

    if (_saving || product == null) return;

    final next = product.publishStatus ==
        AdminPublishStatus.published
        ? AdminPublishStatus.draft
        : AdminPublishStatus.published;

    final publishing =
        next == AdminPublishStatus.published;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          publishing ? '상품 게시' : '상품 게시 중지',
        ),
        content: Text(
          publishing
              ? '현재 서버에 저장된 상품을 게시합니다. '
              '저장하지 않은 수정 내용은 반영되지 않습니다. '
              '이미지와 옵션 등록 상태를 확인해주세요.'
              : '사용자 쇼핑몰에서 해당 상품의 공개를 중지합니다.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: Text(
              publishing ? '게시' : '게시 중지',
            ),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _saving) {
      return;
    }

    setState(() {
      _saving = true;
      _formError = null;
    });

    try {
      await ref
          .read(productsViewModelProvider.notifier)
          .changePublishStatus(product.id, next);

      if (!mounted) return;

      setState(() {
        _editingProduct = product.copyWith(
          publishStatus: next,
        );
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _formError = '게시 상태 변경 실패: $error';
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _showFullPreview() {
    final productId = _editingProduct?.id;

    final variantState = productId == null
        ? null
        : ref.read(
      productVariantsViewModelProvider(productId),
    );

    final activeVariants = productId == null
        ? _draftVariants
        .where((item) => item.active)
        .toList()
        : variantState
        ?.asData
        ?.value
        .where((item) => item.active)
        .toList();

    final colors = activeVariants
        ?.map((item) => item.colorName)
        .toSet()
        .toList() ??
        const <String>[];

    final sizes = activeVariants
        ?.map((item) => item.sizeName)
        .toSet()
        .toList() ??
        const <String>[];

    final optionMessage = variantState?.isLoading == true
        ? '조회 중'
        : variantState?.hasError == true
        ? '조회 실패'
        : '미등록';

    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900, maxHeight: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('실제 화면 미리보기', style: AdminTypography.serif(fontSize: 38)),
                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 680;
                    final image = AspectRatio(
                      aspectRatio: 0.78,
                      child: Container(
                        color: AdminTheme.soft,
                        child: _serverImage(
                          _editingProduct?.mainImageUrl,
                          placeholder: '등록된 이미지 없음',
                        ),
                      ),
                    );
                    final copy = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_line.label}  /  ${_season.text.toUpperCase()}',
                          style: AdminTypography.label(
                            fontSize: 9,
                            color: AdminTheme.muted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _name.text.isEmpty ? '상품명' : _name.text,
                          style: AdminTypography.serif(fontSize: 38),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          formatWon(int.tryParse(_price.text) ?? 0),
                          style: AdminTypography.body(fontSize: 13),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          _description.text,
                          style: AdminTypography.body(fontSize: 12),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          '컬러  ${colors.isEmpty ? optionMessage : colors.join(' / ')}',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '사이즈  ${sizes.isEmpty ? optionMessage : sizes.join(' / ')}',
                        ),
                        const SizedBox(height: 22),
                        Text('핏', style: AdminTypography.label(fontSize: 9)),
                        const SizedBox(height: 6),
                        Text(_fit.text),
                        const SizedBox(height: 18),
                        Text('디테일', style: AdminTypography.label(fontSize: 9)),
                        const SizedBox(height: 6),
                        Text(_detail.text),
                        const SizedBox(height: 18),
                        Text('관리 방법', style: AdminTypography.label(fontSize: 9)),
                        const SizedBox(height: 6),
                        Text(_care.text),
                      ],
                    );
                    if (!wide) {
                      return Column(
                        children: [
                          image,
                          const SizedBox(height: 24),
                          copy,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: image),
                        const SizedBox(width: 30),
                        Expanded(child: copy),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) return '필수 입력 항목입니다.';
    return null;
  }

  String? _positiveNumberValidator(String? value) {
    final number = int.tryParse(value ?? '');
    if (number == null || number <= 0) return '0보다 큰 값을 입력해주세요.';
    return null;
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.index,
    required this.title,
    required this.description,
    required this.child,
    this.dense = false,
  });

  final String index;
  final String title;
  final String description;
  final Widget child;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(dense ? 20 : 24),
      decoration: BoxDecoration(
        color: AdminTheme.background,
        border: Border.all(color: AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  '$index.',
                  style: AdminTypography.label(
                    fontSize: 9,
                    letterSpacing: 1.25,
                    color: AdminTheme.muted,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AdminTypography.serif(
                        fontSize: dense ? 27 : 31,
                        height: 0.95,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      description,
                      style: AdminTypography.body(
                        fontSize: 11,
                        color: AdminTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: dense ? 20 : 28),
          const Divider(height: 1),
          SizedBox(height: dense ? 20 : 28),
          child,
        ],
      ),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 13 : 16,
          vertical: compact ? 10 : 13,
        ),
        decoration: BoxDecoration(
          color: selected ? AdminTheme.text : Colors.transparent,
          border: Border.all(
            color: selected ? AdminTheme.text : AdminTheme.line,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AdminTypography.label(
            fontSize: compact ? 8 : 8.5,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w600,
            color: selected ? AdminTheme.background : AdminTheme.text,
          ),
        ),
      ),
    );
  }
}
