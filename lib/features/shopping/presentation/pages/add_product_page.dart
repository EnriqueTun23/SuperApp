import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/shopping_scope.dart';
import '../../domain/entities/product.dart';
import '../atoms/primary_button.dart';
import '../molecules/app_search_field.dart';
import '../molecules/product_suggestion_tile.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController();
  final _nameController = TextEditingController();
  final _noteController = TextEditingController();
  final _imagePicker = ImagePicker();
  String? _imageBase64;
  String _category = _productCategories.first;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ShoppingScope.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Agregar producto'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primary,
          labelColor: Colors.white,
          tabs: const [
            Tab(text: 'Buscar'),
            Tab(text: 'Manual'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _SearchProductTab(
            searchController: _searchController,
            onAdd: (product) async {
              await controller.addProduct(
                product,
                product.defaultQuantity,
                product.defaultUnit,
                '',
              );
              if (!context.mounted) return;
              _showAddedMessage(context);
            },
          ),
          _ManualProductTab(
            nameController: _nameController,
            noteController: _noteController,
            category: _category,
            imageBase64: _imageBase64,
            categories: _productCategories,
            onCategoryChanged: (value) => setState(() => _category = value),
            onPickImage: _pickImage,
            onClearImage: () => setState(() => _imageBase64 = null),
            onSubmit: () async {
              final name = _nameController.text.trim();
              const quantity = 1.0;
              final category = _category;
              final note = _noteController.text.trim();
              if (name.isEmpty) return;

              const unit = 'pza';
              final product = controller.createManualProduct(
                name: name,
                category: category,
                quantity: quantity,
                unit: unit,
                note: note,
                imageBase64: _imageBase64,
              );
              await controller.addProduct(product, quantity, unit, note);
              if (!context.mounted) return;
              _showAddedMessage(context);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final image = await _imagePicker.pickImage(
      source: source,
      imageQuality: 60,
      maxWidth: 900,
    );
    if (image == null) return;

    final bytes = await image.readAsBytes();
    setState(() => _imageBase64 = base64Encode(bytes));
  }

  void _showAddedMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Producto agregado a tu lista')),
    );
    Navigator.of(context).pop();
  }
}

const _productCategories = [
  '🥬 Frutas y Verduras',
  '🥩 Carnes',
  '🐟 Pescados',
  '🥛 Lácteos',
  '🍞 Panadería',
  '🍚 Abarrotes',
  '🥫 Enlatados',
  '🧂 Condimentos',
  '🍪 Botanas',
  '🥤 Bebidas',
  '❄️ Congelados',
  '🧹 Limpieza',
  '🧴 Higiene',
  '🧻 Papel',
  '💊 Farmacia',
  '🍼 Bebés',
  '🐶 Mascotas',
  '🍳 Cocina',
  '💡 Hogar',
  '🎉 Temporada',
  '📦 Otros',
];

class _SearchProductTab extends StatefulWidget {
  const _SearchProductTab({
    required this.searchController,
    required this.onAdd,
  });

  final TextEditingController searchController;
  final Future<void> Function(Product product) onAdd;

  @override
  State<_SearchProductTab> createState() => _SearchProductTabState();
}

class _SearchProductTabState extends State<_SearchProductTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final controller = ShoppingScope.of(context);
    final results = controller.searchCatalog(_query);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        AppSearchField(
          hint: 'Buscar producto...',
          controller: widget.searchController,
          onChanged: (value) => setState(() => _query = value),
          trailing: _query.isEmpty
              ? const Icon(Icons.search)
              : IconButton(
                  onPressed: () {
                    widget.searchController.clear();
                    setState(() => _query = '');
                  },
                  icon: const Icon(Icons.close),
                ),
        ),
        const SizedBox(height: 20),
        Text(
          _query.isEmpty ? 'Populares' : 'Resultados',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        ...results.map(
          (product) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ProductSuggestionTile(
              product: product,
              onAdd: () => widget.onAdd(product),
              onDelete: _query.isEmpty
                  ? () => _confirmDeleteProduct(context, product)
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Future<void> _confirmDeleteProduct(
    BuildContext context,
    Product product,
  ) async {
    final controller = ShoppingScope.of(context);
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text(
          '¿Quieres eliminar "${product.name}" definitivamente de Populares?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    await controller.deleteCatalogProduct(product.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Producto eliminado de Populares')),
    );
  }
}

class _ManualProductTab extends StatelessWidget {
  const _ManualProductTab({
    required this.nameController,
    required this.noteController,
    required this.category,
    required this.imageBase64,
    required this.categories,
    required this.onCategoryChanged,
    required this.onPickImage,
    required this.onClearImage,
    required this.onSubmit,
  });

  final TextEditingController nameController;
  final TextEditingController noteController;
  final String category;
  final String? imageBase64;
  final List<String> categories;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<ImageSource> onPickImage;
  final VoidCallback onClearImage;
  final Future<void> Function() onSubmit;

  @override
  Widget build(BuildContext context) {
    final categoryOptions = {...categories, category}.toList();
    final image = imageBase64;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: AppTheme.surfaceHigh,
            backgroundImage: image == null
                ? null
                : MemoryImage(base64Decode(image)),
            child: image == null
                ? Text(
                    _iconForCategory(category),
                    style: const TextStyle(fontSize: 34),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () => onPickImage(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Camara'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => onPickImage(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Galeria'),
            ),
            if (image != null) ...[
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Quitar imagen',
                onPressed: onClearImage,
                icon: const Icon(Icons.close),
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),
        TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Nombre del producto',
            hintText: 'Yogur natural',
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          key: ValueKey(category),
          initialValue: category,
          items: categoryOptions
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value != null) onCategoryChanged(value);
          },
          decoration: const InputDecoration(labelText: 'Categoria'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: noteController,
          minLines: 3,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Notas',
            hintText: 'Ej. Marca preferida, presentacion, etc.',
          ),
        ),
        const SizedBox(height: 32),
        PrimaryButton(label: 'Agregar a la lista', onPressed: onSubmit),
      ],
    );
  }

  String _iconForCategory(String value) {
    return switch (value) {
      '🥬 Frutas y Verduras' => '🥬',
      '🥩 Carnes' => '🥩',
      '🐟 Pescados' => '🐟',
      '🥛 Lácteos' => '🥛',
      '🍞 Panadería' => '🍞',
      '🍚 Abarrotes' => '🍚',
      '🥫 Enlatados' => '🥫',
      '🧂 Condimentos' => '🧂',
      '🍪 Botanas' => '🍪',
      '🥤 Bebidas' => '🥤',
      '❄️ Congelados' => '❄️',
      '🧹 Limpieza' => '🧹',
      '🧴 Higiene' => '🧴',
      '🧻 Papel' => '🧻',
      '💊 Farmacia' => '💊',
      '🍼 Bebés' => '🍼',
      '🐶 Mascotas' => '🐶',
      '🍳 Cocina' => '🍳',
      '💡 Hogar' => '💡',
      '🎉 Temporada' => '🎉',
      '📦 Otros' => '📦',
      _ => '➕',
    };
  }
}
