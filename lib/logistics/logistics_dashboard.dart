import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class LogisticsDashboard extends StatefulWidget {
  const LogisticsDashboard({super.key});

  @override
  LogisticsDashboardState createState() => LogisticsDashboardState();
}

class LogisticsDashboardState extends State<LogisticsDashboard> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> requests = [];
  List<Map<String, dynamic>> filteredRequests = [];

  String filterBranch = '';
  DateTime? selectedDate;
  int newRequestCount = 0;
  bool isLoading = true;

  String get firstName =>
      supabase.auth.currentUser?.userMetadata?['full_name']?.split(' ')[0] ??
      '';

  String get role =>
      supabase.auth.currentUser?.userMetadata?['role'] ?? 'Logistics';

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    setState(() => isLoading = true);
    try {
      final response = await supabase
          .from('approved_requests')
          .select()
          .order('created_at', ascending: false);

      requests = List<Map<String, dynamic>>.from(response);
      filteredRequests = List.from(requests);
      newRequestCount =
          requests.where((r) => r['viewed_by_logistics'] == false).length;
    } catch (e) {
      debugPrint('Error fetching approved requests: $e');
    }

    if (!mounted) return;
    setState(() => isLoading = false);
  }

  void filterData() {
    setState(() {
      filteredRequests = requests.where((req) {
        final branchMatch =
            filterBranch.isEmpty ||
            (req['first_name'] ?? '').toString().toLowerCase().contains(
                  filterBranch.toLowerCase(),
                );

        final dateMatch =
            selectedDate == null ||
            DateFormat('yyyy-MM-dd')
                    .format(DateTime.parse(req['created_at'])) ==
                DateFormat('yyyy-MM-dd').format(selectedDate!);

        return branchMatch && dateMatch;
      }).toList();
    });
  }

  void resetFilters() {
    setState(() {
      filterBranch = '';
      selectedDate = null;
      filteredRequests = List.from(requests);
    });
  }

  Future<void> logout() async {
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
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

  Future<void> exportToPDF() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  'Branch Approved Stock Requests',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Table(
                border: pw.TableBorder.all(),
                columnWidths: {
                  0: pw.FlexColumnWidth(3),
                  1: pw.FlexColumnWidth(3),
                  2: pw.FlexColumnWidth(2),
                  3: pw.FlexColumnWidth(2),
                  4: pw.FlexColumnWidth(3),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      pw.Padding(
                        padding: pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Branch',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10),
                        ),
                      ),
                      pw.Padding(
                        padding: pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Product',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10),
                        ),
                      ),
                      pw.Padding(
                        padding: pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Available',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10),
                        ),
                      ),
                      pw.Padding(
                        padding: pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Expected',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10),
                        ),
                      ),
                      pw.Padding(
                        padding: pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Date',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                  ...filteredRequests.map(
                    (r) => pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: pw.EdgeInsets.all(4),
                          child: pw.Text(r['first_name'] ?? '',
                              style: pw.TextStyle(fontSize: 10)),
                        ),
                        pw.Padding(
                          padding: pw.EdgeInsets.all(4),
                          child: pw.Text(r['product_name'] ?? '',
                              style: pw.TextStyle(fontSize: 10)),
                        ),
                        pw.Padding(
                          padding: pw.EdgeInsets.all(4),
                          child: pw.Text('${r['available_qty']}',
                              style: pw.TextStyle(fontSize: 10)),
                        ),
                        pw.Padding(
                          padding: pw.EdgeInsets.all(4),
                          child: pw.Text('${r['expected_qty']}',
                              style: pw.TextStyle(fontSize: 10)),
                        ),
                        pw.Padding(
                          padding: pw.EdgeInsets.all(4),
                          child: pw.Text(
                            DateFormat.yMMMd().format(
                              DateTime.parse(r['created_at']),
                            ),
                            style: pw.TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (_) => pdf.save());
  }

  Widget buildDrawer() {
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
              leading: Icon(Icons.verified),
              title: Text('Approved Stock Requests'),
              onTap: () => Navigator.pop(context),
            ),
            Spacer(),
            ListTile(
              leading: Icon(Icons.logout),
              title: Text('Logout'),
              onTap: logout,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildRequestCard(Map<String, dynamic> request) {
    final formattedDate = DateFormat.yMMMd().format(
      DateTime.parse(request['created_at']),
    );
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(Icons.inventory_2, color: Colors.teal),
        title: Text(
          'Branch: ${request['first_name']}',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Product: ${request['product_name']}'),
            Text('Available Qty: ${request['available_qty']}'),
            Text('Expected Qty: ${request['expected_qty']}'),
            Text('Date: $formattedDate'),
          ],
        ),
      ),
    );
  }

  Widget buildNotificationBell() {
    return Stack(
      children: [
        IconButton(
          icon: Icon(Icons.notifications, size: 28),
          onPressed: () async {
            final unseenRequests = requests
                .where((r) => r['viewed_by_logistics'] == false)
                .toList();

            if (!mounted) return;

            if (unseenRequests.isEmpty) {
              await showModalBottomSheet(
                context: context,
                builder: (_) => Container(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'No new approved stock requests.',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              );
              return;
            }

            await showModalBottomSheet(
              context: context,
              builder: (_) => ListView(
                padding: EdgeInsets.all(10),
                children: unseenRequests.map((r) => buildRequestCard(r)).toList(),
              ),
            );

            for (final r in unseenRequests) {
              await supabase
                  .from('approved_requests')
                  .update({'viewed_by_logistics': true})
                  .eq('id', r['id']);
            }

            await _fetchRequests();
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
                newRequestCount.toString(),
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: buildDrawer(),
      appBar: AppBar(
        title: Text(
          'Approved Requests',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.teal,
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: Icon(Icons.picture_as_pdf), onPressed: exportToPDF),
          IconButton(
            icon: Icon(Icons.filter_alt),
            onPressed: () async {
              DateTime? tempStart;
              DateTime? tempEnd;

              await showDialog(
                context: context,
                builder: (ctx) => StatefulBuilder(
                  builder: (ctx, setModalState) => AlertDialog(
                    title: const Text("Filter by Date Range"),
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
                              requests = requests.where((r) {
                                final d = DateTime.parse(r['created_at']);
                                return d.isAfter(tempStart!
                                        .subtract(const Duration(days: 1))) &&
                                    d.isBefore(
                                        tempEnd!.add(const Duration(days: 1)));
                              }).toList();
                              filteredRequests = List.from(requests);
                            });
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
          buildNotificationBell(),
        ],
      ),
      backgroundColor: Colors.deepPurple.shade50,
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            labelText: 'Filter by Branch',
                          ),
                          onChanged: (value) {
                            filterBranch = value;
                            filterData();
                          },
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.refresh),
                        onPressed: resetFilters,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredRequests.isEmpty
                      ? Center(child: Text('No requests available.'))
                      : ListView(
                          children:
                              filteredRequests.map(buildRequestCard).toList(),
                        ),
                ),
              ],
            ),
    );
  }
}
