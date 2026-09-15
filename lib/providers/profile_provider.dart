import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:retail_customer/services/api_service.dart';

class ProfileProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool isLoading = false;
  String? error;
  bool xReset = false;
  Future<bool> updateProfile({
    required String name,
    String? phone,
    String? password,
    XFile? image,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();
    xReset = false;
    try {
      final formData = FormData();

      formData.fields.add(
        MapEntry('name', name),
      );

      if (phone != null) {
        formData.fields.add(
          MapEntry('phone_number', phone),
        );
        xReset = true;
      }

      if (password != null && password.isNotEmpty && password != "") {
        formData.fields.add(
          MapEntry('password', password),
        );
        xReset = true;
      }

      if (image != null) {
        formData.files.add(
          MapEntry(
            'image',
            await MultipartFile.fromFile(
              image.path,
              filename: image.name,
            ),
          ),
        );
      }

      await _api.updateCustomerProfileMultipart(formData);

      return true;
    } on DioException catch (e) {
      error = _getDioErrorMessage(e);
      return false;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  String _getDioErrorMessage(DioException e) {
    final data = e.response?.data;

    if (data is Map) {
      return data['message']?.toString() ??
          data['error']?.toString() ??
          'Failed to update profile';
    }

    return e.message ?? 'Failed to update profile';
  }
}
