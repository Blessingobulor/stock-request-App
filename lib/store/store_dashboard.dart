import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'store_approved_requests_page.dart';
import 'store_decline_requests_page.dart';

class StoreDashboard extends StatefulWidget {
  const StoreDashboard({super.key});

  @override
  StoreDashboardState createState() => StoreDashboardState();
}

class StoreDashboardState extends State<StoreDashboard> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> requests = [];
  List<Map<String, dynamic>> filteredRequests = [];

  String filterName = '';
  DateTime? selectedDate;
  int newRequestCount = 0;
  bool isLoading = true;

  String get firstName =>
      supabase.auth.currentUser?.userMetadata?['full_name']?.split(' ').first ??
      '';

  String get role =>
      supabase.auth.currentUser?.userMetadata?['role'] ?? 'Store';

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    final resp = await supabase
        .from('stock_requests')
        .select()
        .order('created_at', ascending: false);

    final data = List<Map<String, dynamic>>.from(resp);

    if (!mounted) return;
    setState(() {
      requests = data
          .map((r) => {...r, 'isExpanded': false, 'isEditing': false})
          .toList();
      filteredRequests = requests;
      newRequestCount = requests.where((r) => r['viewed'] == false).length;
      isLoading = false;
    });
  }

  void _filterData() {
    setState(() {
      filteredRequests = requests.where((r) {
        final matchName =
            filterName.isEmpty || r['first_name'].toString().toLowerCase().contains(filterName.toLowerCase());
        final matchDate = selectedDate == null ||
            DateFormat('yyyy-MM-dd').format(DateTime.parse(r['created_at'])) ==
                DateFormat('yyyy-MM-dd').format(selectedDate!);
        return matchName && matchDate;
      }).toList();
    });
  }

  void _resetFilters() {
    setState(() {
      filterName = '';
      selectedDate = null;
      filteredRequests = requests;
    });
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm Logout'),
        content: Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            child: Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await supabase.auth.signOut();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _approveRequest(Map<String, dynamic> req) async {
    try {
      if (req['id'] == null || req['user_id'] == null || req['first_name'] == null) {
        throw Exception('Missing required request data');
      }

      await supabase.from('approved_requests').insert({
        'product_name': req['product_name'],
        'available_qty': req['available_qty'],
        'expected_qty': req['expected_qty'],
        'first_name': req['first_name'],
        'user_id': req['user_id'],
        'created_at': req['created_at'],
      });

      await supabase.from('stock_requests').delete().eq('id', req['id']);
      await _fetchRequests();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Request approved')));
    } catch (e) {
      debugPrint('❌ Error approving request: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to approve')));
    }
  }

  Future<void> _declineRequest(Map<String, dynamic> req) async {
    final TextEditingController commentController = TextEditingController();

    final comment = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Decline Request"),
        content: TextField(
          controller: commentController,
          decoration: InputDecoration(
            hintText: "Enter reason for decline",
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(commentController.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text("Decline"),
          ),
        ],
      ),
    );

    if (comment != null && comment.isNotEmpty) {
      try {
        if (req['id'] == null || req['user_id'] == null || req['first_name'] == null) {
          throw Exception('Missing required request data');
        }

        await supabase.from('decline_requests').insert({
          'product_name': req['product_name'],
          'available_qty': req['available_qty'],
          'expected_qty': req['expected_qty'],
          'first_name': req['first_name'],
          'user_id': req['user_id'],
          'comment': comment,
          'created_at': req['created_at'],
        });

        await supabase.from('stock_requests').delete().eq('id', req['id']);
        await _fetchRequests();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request declined')),
        );
      } catch (e) {
        debugPrint('❌ Error declining request: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to decline request')),
        );
      }
    }
  }

  Future<void> _updateRequest(Map<String, dynamic> request) async {
    await supabase
        .from('stock_requests')
        .update({
          'available_qty': request['available_qty'],
          'expected_qty': request['expected_qty'],
        })
        .eq('id', request['id']);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Request updated")));
  }

  Future<void> _exportPDF() async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (context) => pw.TableHelper.fromTextArray(
          headers: ['Product', 'Branch', 'Available Qty', 'Expected Qty', 'Date'],
          data: filteredRequests.map((req) {
            return [
              req['product_name'],
              req['first_name'],
              req['available_qty'].toString(),
              req['expected_qty'].toString(),
              DateFormat.yMMMd().format(DateTime.parse(req['created_at'])),
            ];
          }).toList(),
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  Widget _buildDrawer() {
    return SizedBox(
      width: 240,
      child: Drawer(
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.symmetric(vertical: 40, horizontal: 16),
              color: Colors.teal,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, color: Colors.teal, size: 30),
                  ),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hi, $firstName',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      Text(
                        'Role: $role',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ListTile(
              leading: Icon(Icons.inventory),
              title: Text('Branch Requests'),
              onTap: () {},
            ),
            ListTile(
              leading: Icon(Icons.hourglass_empty),
              title: Text('Declined Requests'),
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StoreDeclineRequestsPage(),
                  ),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.verified),
              title: Text('Approved Requests'),
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StoreApprovedRequestsPage(),
                  ),
                );
              },
            ),
            Spacer(),
            ListTile(
              leading: Icon(Icons.logout),
              title: Text('Logout'),
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationBell() {
    return Stack(
      children: [
        IconButton(
          icon: Icon(Icons.notifications, color: Colors.white),
          onPressed: () async {
            final newRequests =
                requests.where((r) => r['viewed'] == false).toList();

            if (!mounted) return;

            showModalBottomSheet(
              context: context,
              builder: (_) {
                if (newRequests.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Center(child: Text('No new branch request')),
                  );
                }

                final grouped = newRequests.fold<Map<String, List<Map<String, dynamic>>>>({}, (map, r) {
                  final branch = r['first_name'];
                  if (!map.containsKey(branch)) map[branch] = [];
                  map[branch]!.add(r);
                  return map;
                });

                return ListView(
                  children: grouped.entries
                      .map((e) => _buildBranchCard(e.key, e.value))
                      .toList(),
                );
              },
            );

            final unviewedIds = newRequests.map((r) => r['id']).toList();
            if (unviewedIds.isNotEmpty) {
              await supabase
                  .from('stock_requests')
                  .update({'viewed': true})
                  .filter('id', 'in', unviewedIds);
              await _fetchRequests();
            }
          },
        ),
        if (newRequestCount > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$newRequestCount',
                style: TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBranchCard(String branchName, List<Map<String, dynamic>> branchRequests) {
    bool isExpanded = branchRequests.first['isExpanded'] ?? false;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 600),
        child: Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              ListTile(
                title: Text(
                  branchName,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
                onTap: () {
                  setState(() {
                    final newVal = !isExpanded;
                    for (var r in branchRequests) {
                      r['isExpanded'] = newVal;
                    }
                  });
                },
              ),
              
              if (isExpanded)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Column(
                    children: branchRequests.map((r) {
                      final isEditing = r['isEditing'] ?? false;
                      return Column(
                        children: [
                          Text('Product: ${r['product_name']}'),
                          SizedBox(height: 6),
                          isEditing
                              ? Row(
                                  children: [
                                    Expanded(
                                                                            child: TextFormField(
                                        initialValue: r['available_qty'].toString(),
                                        decoration: InputDecoration(
                                          labelText: 'Available Qty',
                                        ),
                                        keyboardType: TextInputType.number,
                                        onChanged: (val) =>
                                            r['available_qty'] = int.tryParse(val) ?? 0,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: TextFormField(
                                        initialValue: r['expected_qty'].toString(),
                                        decoration: InputDecoration(
                                          labelText: 'Expected Qty',
                                        ),
                                        keyboardType: TextInputType.number,
                                        onChanged: (val) =>
                                            r['expected_qty'] = int.tryParse(val) ?? 0,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  'Available: ${r['available_qty']} | Expected: ${r['expected_qty']}',
                                ),
                          SizedBox(height: 8),
                          Text(
                            'Date: ${DateFormat.yMMMd().format(DateTime.parse(r['created_at']))}',
                            style: TextStyle(color: Colors.grey),
                          ),
                          SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isEditing)
                                Row(
                                  children: [
                                    ElevatedButton(
                                      onPressed: () async {
                                        await _updateRequest(r);
                                        setState(() => r['isEditing'] = false);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                      child: Text('Save'),
                                    ),
                                    SizedBox(width: 10),
                                    OutlinedButton(
                                      onPressed: () {
                                        setState(() => r['isEditing'] = false);
                                        _fetchRequests();
                                      },
                                      child: Text('Cancel'),
                                    ),
                                  ],
                                )
                              else ...[
                                TextButton(
                                  onPressed: () => setState(() => r['isEditing'] = true),
                                  child: Text('Edit'),
                                ),
                                SizedBox(width: 10),
                                ElevatedButton(
                                  onPressed: () => _approveRequest(r),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.teal.shade700,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: Text('Approve'),
                                ),
                                SizedBox(width: 10),
                                ElevatedButton(
                                  onPressed: () => _declineRequest(r),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: Text('Decline'),
                                ),
                              ],
                            ],
                          ),
                          Divider(),
                        ],
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.teal,
        title: Text(
          'Branch Requests Store',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(Icons.picture_as_pdf, color: Colors.white),
            onPressed: _exportPDF,
          ),
          _buildNotificationBell(),
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            labelText: 'Filter by Branch',
                          ),
                          onChanged: (v) {
                            filterName = v;
                            _filterData();
                          },
                        ),
                      ),
                      SizedBox(width: 10),
                      TextButton(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (d != null) {
                            selectedDate = d;
                            _filterData();
                          }
                        },
                        child: Text('Pick Date'),
                      ),
                      IconButton(
                        icon: Icon(Icons.refresh),
                        onPressed: _resetFilters,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredRequests.isEmpty
                      ? Center(child: Text('No stock requests.'))
                      : ListView(
                          children: filteredRequests
                              .fold<Map<String, List<Map<String, dynamic>>>>({}, (map, r) {
                                final branch = r['first_name'];
                                if (!map.containsKey(branch)) map[branch] = [];
                                map[branch]!.add(r);
                                return map;
                              })
                              .entries
                              .map((e) => _buildBranchCard(e.key, e.value))
                              .toList(),
                        ),
                ),
              ],
            ),
    );
  }
}
