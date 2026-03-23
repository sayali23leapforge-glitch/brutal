import 'package:get/get.dart';
import 'dart:async';
import '../models/models.dart';
import '../services/admin_service.dart';

class AdminController extends GetxController {
  late AdminService adminService;
  StreamSubscription<List<AdminUser>>? _usersSubscription;

  // Auth state
  Rx<bool> isAuthenticated = false.obs;
  RxString adminEmail = ''.obs;
  RxString adminUid = ''.obs;
  RxString loginError = ''.obs;
  RxBool isLoading = false.obs;

  // Users state
  RxList<AdminUser> users = RxList<AdminUser>([]);
  RxInt totalUsersCount = 0.obs;
  RxInt currentPage = 0.obs;
  static const int usersPerPage = 20;

  // Dashboard state
  Rx<DashboardStats?> dashboardStats = Rx<DashboardStats?>(null);

  // Ratings state
  RxList<Rating> currentUserRatings = RxList<Rating>([]);

  // Reports state
  RxList<Report> reports = RxList<Report>([]);
  RxString reportFilter = 'all'.obs;

  @override
  void onInit() {
    super.onInit();
    adminService = AdminService();
    checkAuthStatus();
  }

  @override
  void onClose() {
    _usersSubscription?.cancel();
    super.onClose();
  }

  Future<void> checkAuthStatus() async {
    final uid = adminService.getCurrentAdminUid();
    final email = adminService.getCurrentAdminEmail();
    
    if (uid != null && email != null) {
      final isAdmin = await adminService.isCurrentUserAdmin();
      if (isAdmin) {
        isAuthenticated.value = true;
        adminUid.value = uid;
        adminEmail.value = email;
        loadDashboardData();
      } else {
        await adminService.logout();
        isAuthenticated.value = false;
        adminUid.value = '';
        adminEmail.value = '';
      }
    } else {
      isAuthenticated.value = false;
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      isLoading.value = true;
      loginError.value = '';
      
      final success = await adminService.loginAdmin(email, password);
      
      if (success) {
        isAuthenticated.value = true;
        adminEmail.value = adminService.getCurrentAdminEmail() ?? email;
        adminUid.value = adminService.getCurrentAdminUid() ?? '';
        loadDashboardData();
        return true;
      } else {
        loginError.value = 'Admin access denied. Only admins can login.';
        return false;
      }
    } catch (e) {
      loginError.value = 'Login failed: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await _usersSubscription?.cancel();
    _usersSubscription = null;
    await adminService.logout();
    isAuthenticated.value = false;
    adminEmail.value = '';
    adminUid.value = '';
    users.clear();
    dashboardStats.value = null;
    reports.clear();
  }

  // Dashboard
  Future<void> loadDashboardData() async {
    try {
      isLoading.value = true;
      final stats = await adminService.getDashboardStats();
      dashboardStats.value = stats;
    } catch (e) {
      print('Error loading dashboard: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Users
  Future<void> loadUsers({int page = 0}) async {
    try {
      isLoading.value = true;
      currentPage.value = page;
      
      final offset = page * usersPerPage;
      final usersList = await adminService.getAllUsers(
        limit: usersPerPage,
        offset: offset,
      );
      users.value = usersList;

      // Get total count once
      if (page == 0) {
        final count = await adminService.getTotalUsersCount();
        totalUsersCount.value = count;
      }
    } catch (e) {
      print('Error loading users: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadAllUsers() async {
    if (_usersSubscription != null) {
      return;
    }

    isLoading.value = true;
    _usersSubscription = adminService.watchAllUsers().listen(
      (usersList) {
        users.value = usersList;
        totalUsersCount.value = usersList.length;
        isLoading.value = false;
      },
      onError: (error) {
        print('Error listening to users stream: $error');
        isLoading.value = false;
      },
    );
  }

  Future<void> refreshAllUsers() async {
    if (_usersSubscription != null) {
      return;
    }

    await loadAllUsers();
  }

  Future<bool> lockUser(String uid) async {
    try {
      final success = await adminService.lockUser(uid);
      if (success) {
        await refreshAllUsers();
      }
      return success;
    } catch (e) {
      print('Error locking user: $e');
      return false;
    }
  }

  Future<bool> unlockUser(String uid) async {
    try {
      final success = await adminService.unlockUser(uid);
      if (success) {
        await refreshAllUsers();
      }
      return success;
    } catch (e) {
      print('Error unlocking user: $e');
      return false;
    }
  }

  Future<bool> banUser(String uid) async {
    try {
      final success = await adminService.banUser(uid);
      if (success) {
        await refreshAllUsers();
      }
      return success;
    } catch (e) {
      print('Error banning user: $e');
      return false;
    }
  }

  Future<bool> promoteToPremium(String uid, {int days = 30}) async {
    try {
      final success = await adminService.promoteToPremium(uid, days: days);
      if (success) {
        await refreshAllUsers();
      }
      return success;
    } catch (e) {
      print('Error promoting user: $e');
      return false;
    }
  }

  Future<bool> demoteToFree(String uid) async {
    try {
      final success = await adminService.demoteToFree(uid);
      if (success) {
        await refreshAllUsers();
      }
      return success;
    } catch (e) {
      print('Error demoting user: $e');
      return false;
    }
  }

  Future<bool> deleteUser(String uid) async {
    try {
      final success = await adminService.softDeleteUser(uid);
      if (success) {
        await refreshAllUsers();
      }
      return success;
    } catch (e) {
      print('Error deleting user: $e');
      return false;
    }
  }

  // Ratings
  Future<void> loadUserRatings(String username) async {
    try {
      isLoading.value = true;
      print('Controller: Loading ratings for $username');
      final ratings = await adminService.getUserRatings(username);
      print('Controller: Got ${ratings.length} ratings');
      currentUserRatings.value = ratings;
    } catch (e) {
      print('Error loading ratings: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> deleteRating(String ratingId) async {
    try {
      final success = await adminService.deleteRating(ratingId);
      if (success) {
        currentUserRatings.removeWhere((r) => r.id == ratingId);
      }
      return success;
    } catch (e) {
      print('Error deleting rating: $e');
      return false;
    }
  }

  // Reports
  Future<void> loadReports({String filter = 'all'}) async {
    try {
      isLoading.value = true;
      reportFilter.value = filter;
      final reportsList = await adminService.getAllReports(filter: filter);
      reports.value = reportsList;
    } catch (e) {
      print('Error loading reports: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> resolveReport(String reportId, String resolution) async {
    try {
      final success = await adminService.resolveReport(reportId, resolution);
      if (success) {
        await loadReports(filter: reportFilter.value);
      }
      return success;
    } catch (e) {
      print('Error resolving report: $e');
      return false;
    }
  }
}
