import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'authentication/splash_screen.dart';
import 'authentication/signup_page.dart';
import 'authentication/login_page.dart';
import 'authentication/forgot_password_page.dart';
import 'branch/branch_dashboard.dart';
import 'branch/approved_requests_page.dart';
import 'branch/decline_requests_page.dart';
import 'logistics/logistics_dashboard.dart';
import 'store/store_dashboard.dart';
import 'store/store_approved_requests_page.dart';
import 'store/store_decline_requests_page.dart';
import 'admin/admin_dashboard.dart';
import 'admin/admin_users_page.dart';
import 'admin/admin_products_page.dart';
import 'admin/admin_stock_requests_page.dart';
import 'admin/admin_approved_requests_page.dart';
import 'admin/admin_decline_requests_page.dart';
// import 'admin/admin_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://wrlbzyordurczjobjmvl.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndybGJ6eW9yZHVyY3pqb2JqbXZsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTE1NDk3MjksImV4cCI6MjA2NzEyNTcyOX0.bcnkjv9Ty336hZkmCaDJGUlvFruRkBqGtdxlTOHNA0k',
  );

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stock Request App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.deepPurple),
      initialRoute: '/',
      routes: {
        '/': (context) => SplashScreen(),
        '/signup': (context) => SignupPage(),
        '/login': (context) => LoginPage(),
        '/forgotPassword': (context) => ForgotPasswordPage(),
        '/branchDashboard': (context) => BranchDashboard(),
        '/approvedRequests': (context) => ApprovedRequestsPage(),
        '/declineRequests': (context) => DeclineRequestsPage(),
        '/logisticsDashboard': (context) => LogisticsDashboard(),
        '/storeDashboard': (context) => StoreDashboard(),
        '/storeApprovedRequests': (context) => StoreApprovedRequestsPage(),
        '/storeDeclineRequests': (context) => StoreDeclineRequestsPage(),
        '/adminDashboard': (context) => AdminDashboard(),
        '/adminUsers': (context) => AdminUsersPage(),
        '/adminProducts': (context) => AdminProductsPage(),
        '/adminStockRequests': (context) => AdminStockRequestsPage(),
        '/adminApprovedRequests': (context) => AdminApprovedRequestsPage(),
        '/adminDeclineRequests': (context) => AdminDeclineRequestsPage(),

        // '/adminApprovedRequests': (context) => AdminApprovedRequestsPage(),
      },
    );
  }
}
