import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'store_dashboard.dart';
import 'store_decline_requests_page.dart';

class StoreApprovedRequestsPage extends StatefulWidget {
  const StoreApprovedRequestsPage({super.key});

  @override
  State<StoreApprovedRequestsPage> createState() =>
      _StoreApprovedRequestsPageState();
}

class _StoreApprovedRequestsPageState extends State<StoreApprovedRequestsPage> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> approved = [];
  List<Map<String, dynamic>> filtered = [];

  String filterName = '';
  DateTime? startDate;
  DateTime? endDate;
  bool isLoading = true;

  String get firstName =>
      supabase.auth.currentUser?.userMetadata?['full_name']?.split(' ').first ??
      '';

  String get role =>
      supabase.auth.currentUser?.userMetadata?['role'] ?? 'Store';

  @override
  void initState() {
    super.initState();
    _fetchApproved();
  }

  Future<void> _fetchApproved() async {
    setState(() => isLoading = true);
    final resp = await supabase
        .from('approved_requests')
        .select()
        .order('created_at', ascending: false);

    if (!mounted) return;
    setState(() {
      approved = List<Map<String, dynamic>>.from(resp);
      filtered = approved;
      isLoading = false;
    });
  }

  void _filterApproved() {
    if (approved.isEmpty) return;

    final temp = approved.where((r) {
      final matchName =
          filterName.isEmpty ||
          r['first_name'].toString().toLowerCase().contains(
                filterName.toLowerCase(),
              );

      final matchDate = (startDate == null || endDate == null)
          ? true
          : (() {
              final d = DateTime.parse(r['created_at']);
              final onlyDate = DateTime(d.year, d.month, d.day);
              final startOnly =
                  DateTime(startDate!.year, startDate!.month, startDate!.day);
              final endOnly =
                  DateTime(endDate!.year, endDate!.month, endDate!.day);

              return (onlyDate.isAtSameMomentAs(startOnly) ||
                      onlyDate.isAfter(startOnly)) &&
                  (onlyDate.isAtSameMomentAs(endOnly) ||
                      onlyDate.isBefore(endOnly));
            })();

      return matchName && matchDate;
    }).toList();

    setState(() => filtered = temp);
  }

  Future<void> _exportPDF() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
              child: pw.Text(
                '$firstName Approved Requests',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['Branch', 'Product', 'Exp', 'Avl', 'Date'],
              data: filtered
                  .map(
                    (r) => [
                      r['first_name'],
                      r['product_name'],
                      r['expected_qty'].toString(),
                      r['available_qty'].toString(),
                      DateFormat.yMMMd()
                          .format(DateTime.parse(r['created_at'])),
                    ],
                  )
                  .toList(),
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: pw.TextStyle(
                fontSize: 8,
              ),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    await Printing.layoutPdf(onLayout: (_) => pdf.save());
  }

  void _logout() async {
    await supabase.auth.signOut();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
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
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => StoreDashboard()),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.pending_actions),
              title: Text('Decline Requests'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => StoreDeclineRequestsPage()),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.verified),
              title: Text('Approved Requests'),
              onTap: () {},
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

  Widget _buildBranchCard(String branch, List<Map<String, dynamic>> requests) {
    final isExpanded = requests.first['isExpanded'] ?? false;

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
                  branch,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                ),
                onTap: () {
                  setState(() {
                    final newVal = !isExpanded;
                    for (var r in requests) {
                      r['isExpanded'] = newVal;
                    }
                  });
                },
              ),
              if (isExpanded)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: requests.map((r) {
                      final date = DateFormat.yMMMd()
                          .format(DateTime.parse(r['created_at']));
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Product: ${r['product_name']}'),
                            SizedBox(height: 6),
                            Text('Expected Qty: ${r['expected_qty']}'),
                            SizedBox(height: 6),
                            Text('Available Qty: ${r['available_qty']}'),
                            SizedBox(height: 6),
                            Text('Date: $date',
                                style: TextStyle(color: Colors.grey)),
                            Divider(),
                          ],
                        ),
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
  Widget build(BuildContext ctx) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var r in filtered) {
      final branch = r['first_name'] ?? 'Unknown';
      grouped.putIfAbsent(branch, () => []).add(r);
    }

    return Scaffold(
      drawer: _buildDrawer(),
      appBar: AppBar(
        title: Text(
          'Store Approved Requests',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.teal,
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: Icon(Icons.picture_as_pdf), onPressed: _exportPDF),
          IconButton(
            icon: Icon(Icons.filter_alt),
            onPressed: () async {
              DateTime? tempStart = startDate;
              DateTime? tempEnd = endDate;

              await showDialog(
                context: context,
                builder: (ctx) => StatefulBuilder(
                  builder: (ctx, setModalState) => AlertDialog(
                    title: const Text("Filter by Date"),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: tempStart ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setModalState(() => tempStart = picked);
                            }
                          },
                          child: Text(tempStart == null
                              ? "Pick Start Date"
                              : DateFormat.yMMMd().format(tempStart!)),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: tempEnd ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setModalState(() => tempEnd = picked);
                            }
                          },
                          child: Text(tempEnd == null
                              ? "Pick End Date"
                              : DateFormat.yMMMd().format(tempEnd!)),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text("Cancel"),
                      ),
                      TextButton(
                        onPressed: () {
                          if (tempStart != null && tempEnd != null) {
                            setState(() {
                              startDate = tempStart;
                              endDate = tempEnd;
                            });
                            _filterApproved();
                          }
                          Navigator.pop(ctx);
                        },
                        child: const Text("Apply"),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.clear),
            onPressed: () {
              setState(() {
                startDate = null;
                endDate = null;
                filterName = '';
              });
              _fetchApproved();
            },
          ),
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: EdgeInsets.all(16),
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: 'Filter by Branch',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) {
                      filterName = v;
                      _filterApproved();
                    },
                  ),
                ),
                Expanded(
                  child: grouped.isEmpty
                      ? Center(child: Text('No approved requests.'))
                      : ListView(
                          children: grouped.entries
                              .map((entry) =>
                                  _buildBranchCard(entry.key, entry.value))
                              .toList(),
                        ),
                ),
              ],
            ),
    );
  }
}
