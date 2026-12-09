import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/restaurant.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/restaurant_view_model.dart';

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
  final _category = TextEditingController();
  final _address = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  XFile? _selectedImage;
  bool _gettingLocation = false;

  @override
  void initState() {
    super.initState();
    final restaurant = widget.restaurant;
    if (restaurant != null) {
      _name.text = restaurant.name;
      _description.text = restaurant.description;
      _category.text = restaurant.category;
      _address.text = restaurant.address;
      _latitude.text = restaurant.latitude.toString();
      _longitude.text = restaurant.longitude.toString();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _category.dispose();
    _address.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
    );
    if (image != null) {
      setState(() => _selectedImage = image);
    }
  }

  Future<void> _getLocation() async {
    setState(() => _gettingLocation = true);
    try {
      var serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Activa la ubicación del dispositivo.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('El permiso de ubicación fue denegado.');
      }
      final position = await Geolocator.getCurrentPosition();
      _latitude.text = position.latitude.toString();
      _longitude.text = position.longitude.toString();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _gettingLocation = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final restaurantViewModel = context.read<RestaurantViewModel>();
    final auth = context.read<AuthViewModel>();
    final bytes = await _selectedImage?.readAsBytes();
    bool success;
    if (widget.restaurant == null) {
      success = await restaurantViewModel.create(
        name: _name.text.trim(),
        description: _description.text.trim(),
        category: _category.text.trim(),
        address: _address.text.trim(),
        latitude: double.parse(_latitude.text),
        longitude: double.parse(_longitude.text),
        createdBy: auth.user?.uid ?? '',
        imageBytes: bytes,
        imageFileName: _selectedImage?.name,
      );
    } else {
      success = await restaurantViewModel.update(
        widget.restaurant!.copyWith(
          name: _name.text.trim(),
          description: _description.text.trim(),
          category: _category.text.trim(),
          address: _address.text.trim(),
          latitude: double.parse(_latitude.text),
          longitude: double.parse(_longitude.text),
        ),
      );
    }
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.restaurant == null
                ? 'Establecimiento registrado'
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
                onTap: viewModel.saving ? null : _pickImage,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.add_a_photo_outlined, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedImage == null
                              ? (isEditing
                                    ? 'Cambiar fotografía (opcional)'
                                    : 'Agregar fotografía')
                              : _selectedImage!.name,
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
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
            TextFormField(
              controller: _category,
              decoration: const InputDecoration(
                labelText: 'Categoría',
                hintText: 'Restaurante, cafetería, cevichería...',
              ),
              validator: (value) => (value?.trim().isEmpty ?? true)
                  ? 'Ingresa la categoría.'
                  : null,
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
            Row(
              children: [
                Expanded(child: _coordinateField(_latitude, 'Latitud')),
                const SizedBox(width: 12),
                Expanded(child: _coordinateField(_longitude, 'Longitud')),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _gettingLocation ? null : _getLocation,
              icon: _gettingLocation
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: const Text('Usar mi ubicación'),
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

  Widget _coordinateField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final number = double.tryParse(value?.trim() ?? '');
        if (number == null) return 'Valor inválido';
        if (label == 'Latitud' && (number < -90 || number > 90)) {
          return 'Debe estar entre -90 y 90';
        }
        if (label == 'Longitud' && (number < -180 || number > 180)) {
          return 'Debe estar entre -180 y 180';
        }
        return null;
      },
    );
  }
}
