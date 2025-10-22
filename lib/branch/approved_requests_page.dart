import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;

class ApprovedRequestsPage extends StatefulWidget {
  const ApprovedRequestsPage({super.key});

  @override
  State<ApprovedRequestsPage> createState() => _ApprovedRequestsPageState();
}

class _ApprovedRequestsPageState extends State<ApprovedRequestsPage> {
  final SupabaseClient supabase = Supabase.instance.client;
  List<Map<String, dynamic>> approvedRequests = [];
  DateTime? startDate;
  DateTime? endDate;
  bool isLoading = true;

  String get firstName =>
      supabase.auth.currentUser?.userMetadata?['full_name']?.split(' ').first ??
      '';

  @override
  void initState() {
    super.initState();
    _fetchApprovedRequests();
  }

  Future<void> _fetchApprovedRequests() async {
    setState(() => isLoading = true);

    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');

      final response = await supabase
          .from('approved_requests')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      var list = List<Map<String, dynamic>>.from(response);

      // Normalize date to YYYY-MM-DD (ignore time)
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

      if (mounted) {
        setState(() {
          approvedRequests = list;
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching approved requests: $e');
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _exportToPDF() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  '$firstName Approved Stock Requests',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 16),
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
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Branch',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Product',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Expected',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Available',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Date',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                  ),
                  ...approvedRequests.map(
                    (r) => pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            r['first_name'] ?? '',
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            r['product_name'] ?? '',
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            '${r['expected_qty']}',
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            '${r['available_qty']}',
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            DateFormat.yMMMd().format(
                              DateTime.parse(r['created_at']),
                            ),
                            style: pw.TextStyle(fontSize: 8),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.deepPurple.shade50,
      appBar: AppBar(
        title: Text(
          '$firstName Approved Requests',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.teal,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: _exportToPDF,
          ),
          IconButton(
            icon: const Icon(Icons.filter_alt),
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
                          }
                          Navigator.pop(context); // pop immediately

                          // run fetch in background
                          _fetchApprovedRequests();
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
          ? const Center(child: CircularProgressIndicator())
          : approvedRequests.isEmpty
              ? const Center(child: Text('No approved requests found'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: approvedRequests.length,
                  itemBuilder: (ctx, i) {
                    final r = approvedRequests[i];
                    final date = DateFormat.yMMMd().format(
                      DateTime.parse(r['created_at']),
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.teal.withAlpha(25),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        title: Text(
                          r['first_name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.teal,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 6),
                            Text('Product: ${r['product_name']}'),
                            Text('Expected Qty: ${r['expected_qty']}'),
                            Text('Available Qty: ${r['available_qty']}'),
                            Text('Date: $date'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
