import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'store_dashboard.dart';
import 'store_approved_requests_page.dart';

class StoreDeclineRequestsPage extends StatefulWidget {
  const StoreDeclineRequestsPage({super.key});

  @override
  State<StoreDeclineRequestsPage> createState() =>
      _StoreDeclineRequestsPageState();
}

class _StoreDeclineRequestsPageState extends State<StoreDeclineRequestsPage> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> decline = [];
  List<Map<String, dynamic>> filtered = [];

  String filterName = '';
  bool isLoading = true;

  DateTime? startDate;
  DateTime? endDate;

  String get firstName =>
      supabase.auth.currentUser?.userMetadata?['full_name']?.split(' ').first ??
      '';

  String get role =>
      supabase.auth.currentUser?.userMetadata?['role'] ?? 'Store';

  @override
  void initState() {
    super.initState();
    _fetchDecline();
  }

  Future<void> _fetchDecline() async {
    setState(() => isLoading = true);
    final resp = await supabase
        .from('decline_requests')
        .select()
        .order('created_at', ascending: false);

    if (!mounted) return;
    var list = List<Map<String, dynamic>>.from(resp)
        .map((r) => {...r, 'isExpanded': false})
        .toList();

    // Normalize date
    DateTime normalize(DateTime d) => DateTime(d.year, d.month, d.day);

    if (startDate != null && endDate != null) {
      final s = normalize(startDate!);
      final e = normalize(endDate!);

      list = list.where((r) {
        final d = normalize(DateTime.parse(r['created_at']));
        return (d.isAtSameMomentAs(s) || d.isAfter(s)) &&
            (d.isAtSameMomentAs(e) || d.isBefore(e));
      }).toList();
    }

    setState(() {
      decline = list;
      filtered = decline;
      isLoading = false;
    });
  }

  void _filterDecline() {
    final temp = decline.where((r) {
      final matchName =
          filterName.isEmpty ||
          r['first_name']
              .toString()
              .toLowerCase()
              .contains(filterName.toLowerCase());

      return matchName;
    }).toList();

    setState(() => filtered = temp);
  }

  Future<void> _exportPDF() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
              child: pw.Text(
                'Store Declined Requests Report',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'Generated on: ${DateFormat.yMMMd().add_jm().format(DateTime.now())}',
              style: pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey,
              ),
            ),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: [
                'Branch',
                'Product',
                'Exp',
                'Avl',
                'Date',
                'Comment'
              ],
              data: filtered
                  .map(
                    (r) => [
                      r['first_name'],
                      r['product_name'],
                      r['expected_qty'].toString(),
                      r['available_qty'].toString(),
                      DateFormat.yMMMd()
                          .format(DateTime.parse(r['created_at'])),
                      r['comment'] ?? '',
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
              headerDecoration: pw.BoxDecoration(
                color: PdfColors.grey300,
              ),
              cellAlignment: pw.Alignment.centerLeft,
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
              title: Text('Declined Requests'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => StoreDeclineRequestsPage()),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.verified),
              title: Text('Approved Requests'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => StoreApprovedRequestsPage()),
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

  Widget _buildDeclineCard(Map<String, dynamic> r) {
    final isExpanded = r['isExpanded'] ?? false;
    final date = DateFormat.yMMMd().format(DateTime.parse(r['created_at']));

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
                  r['first_name'],
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                ),
                onTap: () {
                  setState(() => r['isExpanded'] = !isExpanded);
                },
              ),
              if (isExpanded)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Product: ${r['product_name']}'),
                      SizedBox(height: 6),
                      Text('Expected Qty: ${r['expected_qty']}'),
                      SizedBox(height: 6),
                      Text('Available Qty: ${r['available_qty']}'),
                      SizedBox(height: 6),
                      Text('Comment: ${r['comment'] ?? 'N/A'}'),
                      SizedBox(height: 6),
                      Text('Date: $date', style: TextStyle(color: Colors.grey)),
                    ],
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
    return Scaffold(
      drawer: _buildDrawer(),
      appBar: AppBar(
        title: Text(
          'Store Declined Requests',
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
                      onPressed: () async {
                        if (tempStart != null && tempEnd != null) {
                          setState(() {
                            startDate = tempStart;
                            endDate = tempEnd;
                          });
                          await _fetchDecline();
                        }

                        if (!ctx.mounted) return; // guard the dialog context
                        Navigator.pop(ctx);
                      },
                      child: const Text("Apply"),
                    )

                    ],
                  ),
                ),
              );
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
                      _filterDecline();
                    },
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(child: Text('No declined requests.'))
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (_, i) =>
                              _buildDeclineCard(filtered[i]),
                        ),
                ),
              ],
            ),
    );
  }
}
