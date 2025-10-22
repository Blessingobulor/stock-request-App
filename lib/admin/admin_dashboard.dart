// lib/admin/admin_dashboard.dart
import 'package:flutter/material.dart';
import '../widgets/admin_drawer.dart';
import 'admin_users_page.dart';
import 'admin_products_page.dart';
import 'admin_approved_requests_page.dart';
import 'admin_stock_requests_page.dart';
import 'admin_decline_requests_page.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String _selectedTitle = 'Users';
  Widget _selectedPage = const AdminUsersPage();

      void _onPageSelected(String title) {
      setState(() {
        _selectedTitle = title;
        switch (title) {
          case 'Users':
            _selectedPage = const AdminUsersPage();
            break;
          case 'Products':
            _selectedPage = const AdminProductsPage();
            break;
          case 'Stock Requests':
            _selectedPage = const AdminStockRequestsPage();
            break;
          case 'Approved Requests':
            _selectedPage = const AdminApprovedRequestsPage();
            break;
          case 'Declined Requests':
            _selectedPage = const AdminDeclineRequestsPage();
            break;
          default:
            _selectedPage = const Center(child: Text('Page not found'));
        }
      });
    }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$_selectedTitle Management'),
        backgroundColor: Colors.teal,
        elevation: 4,
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: AdminDrawer(
        onSelect: _onPageSelected,
        currentPage: _selectedTitle,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: Container(
          key: ValueKey(_selectedTitle),
          padding: const EdgeInsets.all(16),
          child: _selectedPage,
        ),
      ),
    );
  }
}
