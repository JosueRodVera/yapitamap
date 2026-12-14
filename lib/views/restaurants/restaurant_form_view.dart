import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:latlong2/latlong.dart';

import '../../models/restaurant.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/restaurant_view_model.dart';
import '../map/location_picker_view.dart';

class RestaurantFormView extends StatefulWidget {
  const RestaurantFormView({super.key, this.restaurant});

  final Restaurant? restaurant;

  @override
  State<RestaurantFormView> createState() => _RestaurantFormViewState();
}

class _RestaurantFormViewState extends State<RestaurantFormView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  final List<XFile> _selectedImages = [];
  String? _category;
  LatLng? _selectedLocation;
  static const _categories = [
    'Restaurante',
    'Cafetería',
    'Comida rápida',
    'Pizzería',
    'Hamburguesería',
    'Parrillada',
    'Comida tradicional',
    'Comida internacional',
    'Postres y heladerías',
    'Bar y otros establecimientos gastronómicos',
  ];

  @override
  void initState() {
    super.initState();
    final restaurant = widget.restaurant;
    if (restaurant != null) {
      _name.text = restaurant.name;
      _description.text = restaurant.description;
      _category = _categories.contains(restaurant.category)
          ? restaurant.category
          : null;
      _address.text = restaurant.address;
      if (restaurant.latitude != 0 || restaurant.longitude != 0) {
        _selectedLocation = LatLng(restaurant.latitude, restaurant.longitude);
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final images = await ImagePicker().pickMultiImage(imageQuality: 82);
    if (images.isNotEmpty) {
      setState(() {
        _selectedImages
          ..clear()
          ..addAll(images);
      });
    }
  }

  Future<void> _selectLocation() async {
    final selected = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => LocationPickerView(initialLocation: _selectedLocation),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _selectedLocation = selected);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final location = _selectedLocation;
    if (location == null ||
        location.latitude.abs() > 90 ||
        location.longitude.abs() > 180) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecciona la ubicación del establecimiento en el mapa.',
          ),
        ),
      );
      return;
    }
    final restaurantViewModel = context.read<RestaurantViewModel>();
    final auth = context.read<AuthViewModel>();
    final imageBytes = <Uint8List>[];
    final imageNames = <String>[];
    for (final image in _selectedImages) {
      imageBytes.add(await image.readAsBytes());
      imageNames.add(image.name);
    }
    bool success;
    if (widget.restaurant == null) {
      success = await restaurantViewModel.create(
        name: _name.text.trim(),
        description: _description.text.trim(),
        category: _category!,
        address: _address.text.trim(),
        latitude: location.latitude,
        longitude: location.longitude,
        createdBy: auth.user?.uid ?? '',
        imageBytesList: imageBytes,
        imageNames: imageNames,
      );
    } else {
      final updated = widget.restaurant!.copyWith(
        name: _name.text.trim(),
        description: _description.text.trim(),
        category: _category!,
        address: _address.text.trim(),
        latitude: location.latitude,
        longitude: location.longitude,
      );
      success = widget.restaurant!.status == 'rejected'
          ? await restaurantViewModel.resubmit(updated)
          : await restaurantViewModel.update(updated);
    }
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.restaurant == null
                ? (restaurantViewModel.notificationWarning == null
                      ? 'Establecimiento registrado'
                      : 'Establecimiento registrado; '
                            '${restaurantViewModel.notificationWarning}')
                : 'Información actualizada',
          ),
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RestaurantViewModel>();
    final isEditing = widget.restaurant != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? 'Actualizar establecimiento'
              : 'Registrar establecimiento',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: InkWell(
                onTap: viewModel.saving ? null : _pickImages,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.add_a_photo_outlined, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedImages.isEmpty
                              ? (isEditing
                                    ? 'Agregar fotografías adicionales'
                                    : 'Agregar fotografías')
                              : '${_selectedImages.length} fotografía(s) seleccionada(s)',
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
            if (_selectedImages.isNotEmpty)
              SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _selectedImages.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    return FutureBuilder<Uint8List>(
                      future: _selectedImages[index].readAsBytes(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const SizedBox(
                            width: 110,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                snapshot.data!,
                                width: 110,
                                height: 110,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              right: 2,
                              top: 2,
                              child: IconButton(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => setState(
                                  () => _selectedImages.removeAt(index),
                                ),
                                icon: const Icon(Icons.close, size: 18),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            if (!viewModel.cloudinaryConfigured)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Cloudinary no está configurado. La fotografía se omitirá '
                    'hasta definir CLOUDINARY_CLOUD_NAME y '
                    'CLOUDINARY_UPLOAD_PRESET.',
                  ),
                ),
              ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? 'Ingresa el nombre.' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              menuMaxHeight: 360,
              decoration: const InputDecoration(labelText: 'Categoría'),
              items: _categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(
                        category,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _category = value),
              validator: (value) =>
                  value == null ? 'Selecciona una categoría.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(labelText: 'Dirección'),
              validator: (value) => (value?.trim().isEmpty ?? true)
                  ? 'Ingresa la dirección.'
                  : null,
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: Icon(
                  _selectedLocation == null
                      ? Icons.add_location_alt_outlined
                      : Icons.location_on,
                  color: _selectedLocation == null
                      ? null
                      : const Color(0xFF43A047),
                ),
                title: const Text('Ubicación del establecimiento'),
                subtitle: Text(
                  _selectedLocation == null
                      ? 'Todavía no has seleccionado una ubicación'
                      : '${_selectedLocation!.latitude.toStringAsFixed(6)}, '
                            '${_selectedLocation!.longitude.toStringAsFixed(6)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: viewModel.saving ? null : _selectLocation,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: viewModel.saving ? null : _selectLocation,
              icon: const Icon(Icons.map_outlined),
              label: Text(
                _selectedLocation == null
                    ? 'Seleccionar ubicación en el mapa'
                    : 'Cambiar ubicación en el mapa',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Descripción'),
              validator: (value) => (value?.trim().isEmpty ?? true)
                  ? 'Ingresa una descripción.'
                  : null,
            ),
            if (viewModel.error != null) ...[
              const SizedBox(height: 12),
              Text(
                viewModel.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: viewModel.saving ? null : _save,
              child: viewModel.saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isEditing ? 'Guardar cambios' : 'Registrar'),
            ),
          ],
        ),
      ),
    );
  }
}
