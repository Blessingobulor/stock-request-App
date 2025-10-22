import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminDrawer extends StatelessWidget {
  final Function(String) onSelect;
  final String currentPage;

  const AdminDrawer({
    super.key,
    required this.onSelect,
    required this.currentPage,
  });

  String get firstName =>
      Supabase.instance.client.auth.currentUser?.userMetadata?['full_name']
          ?.split(' ')[0] ??
      '';

  String get role =>
      Supabase.instance.client.auth.currentUser?.userMetadata?['role'] ??
      'Admin';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 250, // Reduced drawer width
      child: Drawer(
        backgroundColor: Colors.deepPurple.shade50,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
              color: Colors.teal,
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, color: Colors.deepPurple, size: 30),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hi, $firstName',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                        Text(
                          'Role: $role',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _buildNavItem(context, Icons.people, 'Users'),
            _buildNavItem(context, Icons.inventory_2, 'Products'),
            _buildNavItem(context, Icons.pending_actions, 'Stock Requests'),
            _buildNavItem(context, Icons.check_circle, 'Approved Requests'),
            _buildNavItem(context, Icons.cancel, 'Declined Requests'),
            const Spacer(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () => _confirmLogout(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, IconData icon, String label) {
    return ListTile(
      leading: Icon(icon, color: Colors.deepPurple),
      title: Text(label),
      selected: label == currentPage,
      selectedTileColor: Colors.deepPurple.shade100,
      onTap: () {
        onSelect(label);
        Navigator.pop(context); // Close the drawer
      },
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await Supabase.instance.client.auth.signOut();
      // Replace to login screen
      if (context.mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    }
  }
}
