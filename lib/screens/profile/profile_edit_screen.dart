import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:retail_customer/models/country.dart';
import 'package:retail_customer/providers/auth_provider.dart';
import 'package:retail_customer/providers/cart_provider.dart';
import 'package:retail_customer/providers/country_provider.dart';
import 'package:retail_customer/providers/profile_provider.dart';
import 'package:retail_customer/screens/auth/login_screen.dart';
import 'package:retail_customer/utils/constants.dart';
import 'package:permission_handler/permission_handler.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late String _initialPhone;
  String? _storedImage;
  bool _dialCodeStripped = false;
  final TextEditingController _passwordController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  XFile? _selectedImage;

  bool _obscurePassword = true;
  String id = '';
  @override
  void initState() {
    super.initState();

    final auth = context.read<AuthProvider>();

    _nameController = TextEditingController(
      text: auth.customerName ?? '',
    );

    _initialPhone = (auth.phoneNumber ?? '').trim();
    _phoneController = TextEditingController(text: _initialPhone);
    _storedImage = auth.customerImage;
    id = AppConstants.customerIdKey;

    // For the dial code prefix on the phone field.
    context.read<CountryProvider>().loadCountries();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stripDialCodeFromStoredPhone();
  }

  /// The stored phone number may include the country dial code. Show only
  /// the local number in the field (the dial code lives in the prefix).
  void _stripDialCodeFromStoredPhone() {
    if (_dialCodeStripped) return;
    final countries = context.read<CountryProvider>();
    final selected = countries.selectedCountry;
    if (countries.isLoading || selected == null) return;
    _dialCodeStripped = true;

    var digits = _initialPhone.startsWith('+')
        ? _initialPhone.substring(1)
        : _initialPhone;
    final dial = selected.dialCode.startsWith('+')
        ? selected.dialCode.substring(1)
        : selected.dialCode;
    if (dial.isNotEmpty && digits.startsWith(dial)) {
      digits = digits.substring(dial.length).trim();
      if (digits != _initialPhone) {
        setState(() {
          _initialPhone = digits;
          _phoneController.text = digits;
        });
      }
    }
  }

  Future<void> _showCountryPicker() async {
    final countryProvider = context.read<CountryProvider>();
    final selectedCountry = await showModalBottomSheet<Country>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        var query = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final matchingCountries =
                countryProvider.countries.where((country) {
              final searchableText =
                  '${country.code} ${country.dialCode}'.toLowerCase();
              return searchableText.contains(query.toLowerCase());
            }).toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SizedBox(
                  height: MediaQuery.sizeOf(context).height * .7,
                  child: Column(
                    children: [
                      const ListTile(title: Text('Select country code')),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          autofocus: true,
                          decoration: const InputDecoration(
                            hintText: 'Search country or dial code',
                            prefixIcon: Icon(Icons.search),
                          ),
                          onChanged: (value) =>
                              setModalState(() => query = value.trim()),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: matchingCountries.isEmpty
                            ? const Center(child: Text('No countries found'))
                            : ListView.builder(
                                itemCount: matchingCountries.length,
                                itemBuilder: (context, index) {
                                  final country = matchingCountries[index];
                                  return ListTile(
                                    title: Text(country.label),
                                    trailing: country ==
                                            countryProvider.selectedCountry
                                        ? const Icon(Icons.check)
                                        : null,
                                    onTap: () =>
                                        Navigator.pop(context, country),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (selectedCountry != null && mounted) {
      countryProvider.selectCountry(selectedCountry);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // final ImagePicker _picker = ImagePicker();

  Future<XFile?> pickProfileImage(BuildContext context) async {
    try {
      PermissionStatus status = await Permission.photos.status;

      // Ask for permission if needed.
      if (status.isDenied) {
        status = await Permission.photos.request();
      }

      // Permission granted.
      if (status.isGranted || status.isLimited) {
        return await _picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 80,
        );
      }

      // User permanently denied permission.
      if (status.isPermanentlyDenied) {
        if (!context.mounted) return null;

        await showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Photo Permission Required"),
            content: const Text(
              "Please allow photo access from Settings to select a profile picture.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  // await openAppSettings();
                },
                child: const Text("Open Settings"),
              ),
            ],
          ),
        );

        return null;
      }

      // Restricted or denied.
      if (!context.mounted) return null;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Photo permission is required."),
        ),
      );

      return null;
    } catch (e) {
      if (!context.mounted) return null;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Image picker error: $e"),
        ),
      );

      return null;
    }
  }

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image == null) return;

      setState(() {
        _selectedImage = image;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to select image: $e'),
        ),
      );
    }
  }

  ImageProvider<Object>? _profileImageProvider(String? storedImage) {
    if (_selectedImage != null) {
      return FileImage(File(_selectedImage!.path));
    }

    if (storedImage != null && storedImage.isNotEmpty) {
      return NetworkImage(storedImage);
    }

    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final provider = context.read<ProfileProvider>();
    final phone = _phoneController.text.trim();

    final success = await provider.updateProfile(
      name: _nameController.text.trim(),
      phone: phone == _initialPhone ? null : phone,
      password: _passwordController.text.trim(),
      image: _selectedImage,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
        ),
      );
      final profile = context.read<ProfileProvider>();
      if (profile.xReset) {
        final auth = context.read<AuthProvider>();
        await auth.logout();
        await context.read<CartProvider>().clear();
        await Future.delayed(const Duration(milliseconds: 100));

        // Navigator.pop(context, true);
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const LoginScreen(),
          ),
          (route) => false,
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.error ?? 'Failed to update profile',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    final countries = context.watch<CountryProvider>();
    final storedImage = _storedImage;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
      ),
      body: AbsorbPointer(
        absorbing: provider.isLoading,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 55,
                        backgroundImage: _profileImageProvider(storedImage),
                        child: _selectedImage == null &&
                                (storedImage == null || storedImage.isEmpty)
                            ? const Icon(
                                Icons.person,
                                size: 55,
                              )
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.blue,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Name is required';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  prefixIconConstraints: const BoxConstraints(),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 12, right: 8),
                    child: countries.isLoading
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : countries.countries.isEmpty
                            ? InkWell(
                                onTap: () => context
                                    .read<CountryProvider>()
                                    .loadCountries(),
                                child: const Icon(Icons.phone),
                              )
                            : InkWell(
                                // onTap:/ _showCountryPicker,
                                borderRadius: BorderRadius.circular(4),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                        countries.selectedCountry?.label ?? ''),
                                    // const Icon(Icons.arrow_drop_down),
                                  ],
                                ),
                              ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Phone number is required';
                  }

                  // if (countries.selectedCountry == null) {
                  //   return 'Select a country code';
                  // }

                  final phone = value.trim();

                  if (phone.length < 9 || phone.length > 11) {
                    return 'Phone number must be 9-11 digits';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'New Password',
                  hintText: 'Leave empty to keep current password',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return null;
                  }

                  if (value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 30),
              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: provider.isLoading ? null : _save,
                  child: provider.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
