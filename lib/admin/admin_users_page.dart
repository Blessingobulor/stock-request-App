import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final SupabaseClient supabase = Supabase.instance.client;

  List<dynamic> users = [];
  List<dynamic> filteredUsers = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchUsers();
  }

  // Fetch all users from Supabase users table
  Future<void> fetchUsers() async {
    setState(() {
      isLoading = true;
    });

    final response = await supabase.from('users').select();

    setState(() {
      users = response;
      filteredUsers = response;
      isLoading = false;
    });
  }

  // Format timestamp to readable date string
  String formatDate(String? timestamp) {
    if (timestamp == null) return 'N/A';
    final dateTime = DateTime.tryParse(timestamp);
    return dateTime != null
        ? DateFormat('yyyy-MM-dd hh:mm a').format(dateTime)
        : 'Invalid date';
  }

  // Check if user is considered active (last login within 30 minutes)
  bool isActive(String? lastSignin) {
    if (lastSignin == null) return false;
    final lastLogin = DateTime.tryParse(lastSignin);
    if (lastLogin == null) return false;
    return DateTime.now().difference(lastLogin).inMinutes <= 30;
  }

  // Filter user list by name or email
  void filterUsers(String query) {
    final lowercaseQuery = query.toLowerCase();
    final results = users.where((user) {
      final name = (user['first_name'] ?? '').toLowerCase();
      final email = (user['email_address'] ?? '').toLowerCase();
      return name.contains(lowercaseQuery) || email.contains(lowercaseQuery);
    }).toList();

    setState(() {
      filteredUsers = results;
    });
  }

  // Delete user from users table
  Future<void> deleteUser(String userId) async {
    await supabase.from('users').delete().eq('id', userId);
    fetchUsers();
  }

  // Restrict or unrestrict user login
  Future<void> toggleRestriction(String userId, bool restrict) async {
    await supabase.from('users').update({'is_restricted': restrict}).eq('id', userId);
    fetchUsers();
  }

  // Export users as PDF
  Future<void> exportUsersToPDF() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
              child: pw.Text(
                'Users Management',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headers: [
                'First Name',
                'Email',
                'Role',
                'Created At',
                'Last Login',
                'Active',
                'Restricted',
              ],
              data: filteredUsers.map((user) {
                return [
                  user['first_name'] ?? '',
                  user['email_address'] ?? '',
                  user['role'] ?? '',
                  formatDate(user['created_at']),
                  formatDate(user['last_signin']),
                  isActive(user['last_signin']) ? 'Yes' : 'No',
                  (user['is_restricted'] ?? false) ? 'Yes' : 'No',
                ];
              }).toList(),
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: exportUsersToPDF,
        label: const Text('Export PDF'),
        icon: const Icon(Icons.picture_as_pdf),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),

            // Search bar
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search users...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: filterUsers,
            ),

            const SizedBox(height: 12),

            // User count
            Text(
              'Total Users: ${filteredUsers.length}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.teal,
              ),
            ),

            const SizedBox(height: 8),

            // User list
            Expanded(
              child: ListView.builder(
                itemCount: filteredUsers.length,
                itemBuilder: (context, index) {
                  final user = filteredUsers[index];
                  final isRestricted = user['is_restricted'] ?? false;

                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.person, color: Colors.teal),
                      title: Text(
                        user['first_name'] ?? 'No Name',
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user['email_address'] ?? 'No Email',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            "Role: ${user['role'] ?? 'No Role'}",
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            "Created: ${formatDate(user['created_at'])}",
                            style: const TextStyle(fontSize: 12),
                          ),
                          if (user['last_signin'] != null)
                            Text(
                              "Last Login: ${formatDate(user['last_signin'])}",
                              style: const TextStyle(fontSize: 12),
                            ),
                          if (isActive(user['last_signin']))
                            const Text(
                              "🟢 Active now",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          if (isRestricted)
                            const Text(
                              "🔒 Restricted",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.red,
                              ),
                            ),
                        ],
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'delete') {
                            deleteUser(user['id']);
                          } else if (value == 'restrict') {
                            toggleRestriction(user['id'], true);
                          } else if (value == 'unrestrict') {
                            toggleRestriction(user['id'], false);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete User', style: TextStyle(fontSize: 12)),
                          ),
                          if (!isRestricted)
                            const PopupMenuItem(
                              value: 'restrict',
                              child: Text('Restrict Login', style: TextStyle(fontSize: 12)),
                            ),
                          if (isRestricted)
                            const PopupMenuItem(
                              value: 'unrestrict',
                              child: Text('Unrestrict Login', style: TextStyle(fontSize: 12)),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
