import 'package:flutter/foundation.dart';
import 'package:retail_customer/models/branch.dart';
import 'package:retail_customer/services/api_service.dart';
import 'package:retail_customer/utils/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BranchProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<Branch> branches = [];
  Branch? activeBranch;
  bool loading = false;

  String? get activeBranchId => activeBranch?.pathId;

  Future<void> fetch() async {
    loading = true;
    notifyListeners();
    try {
      final res = await _api.getBranches();
      final body = res.data['body'] ?? res.data;
      if (body is List) {
        branches = body
            .map((e) => Branch.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(AppConstants.activeBranchKey);
      if (saved != null && branches.isNotEmpty) {
        activeBranch = branches.firstWhere(
          (b) => b.pathId == saved,
          orElse: () => branches.first,
        );
      } else if (branches.isNotEmpty) {
        activeBranch = branches.first;
      }
    } catch (_) {}
    loading = false;
    notifyListeners();
  }

  Future<void> setActive(Branch b) async {
    activeBranch = b;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.activeBranchKey, b.pathId);
    notifyListeners();
  }
}
