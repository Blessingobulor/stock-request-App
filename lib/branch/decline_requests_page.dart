import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;

class DeclineRequestsPage extends StatefulWidget {
  const DeclineRequestsPage({super.key});

  @override
  State<DeclineRequestsPage> createState() => _DeclineRequestsPageState();
}

class _DeclineRequestsPageState extends State<DeclineRequestsPage> {
  final SupabaseClient supabase = Supabase.instance.client;
  List<Map<String, dynamic>> declineRequests = [];
  DateTime? startDate;
  DateTime? endDate;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDeclineRequests();
  }

  Future<void> _fetchDeclineRequests() async {
    setState(() => isLoading = true);

    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');

      final response = await supabase
          .from('decline_requests')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      var list = List<Map<String, dynamic>>.from(response);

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
          declineRequests = list;
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching decline requests: $e');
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
                  declineRequests.isNotEmpty
                      ? "${declineRequests.first['first_name']}'s Declined Stock Requests"
                      : "Declined Stock Requests",
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 16),
              pw.Table(
                border: pw.TableBorder.all(),
                columnWidths: {
                  0: pw.FlexColumnWidth(2),
                  1: pw.FlexColumnWidth(3),
                  2: pw.FlexColumnWidth(2),
                  3: pw.FlexColumnWidth(2),
                  4: pw.FlexColumnWidth(3),
                  5: pw.FlexColumnWidth(4),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      _pdfHeaderCell('First Name'),
                      _pdfHeaderCell('Product'),
                      _pdfHeaderCell('Expected'),
                      _pdfHeaderCell('Available'),
                      _pdfHeaderCell('Date'),
                      _pdfHeaderCell('Comments'),
                    ],
                  ),
                  ...declineRequests.map(
                    (r) => pw.TableRow(
                      children: [
                        _pdfCell(r['first_name'] ?? ''),
                        _pdfCell(r['product_name'] ?? ''),
                        _pdfCell('${r['expected_qty']}'),
                        _pdfCell('${r['available_qty']}'),
                        _pdfCell(
                          DateFormat.yMMMd().format(
                            DateTime.parse(r['created_at']),
                          ),
                        ),
                        _pdfCell(r['comment'] ?? ''),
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

  pw.Widget _pdfHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight: pw.FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  pw.Widget _pdfCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: const pw.TextStyle(
          fontSize: 9,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.deepPurple.shade50,
      appBar: AppBar(
        title: Text(
          declineRequests.isNotEmpty
              ? "${declineRequests.first['first_name']}'s Declined Requests"
              : "Declined Requests",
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
                        onPressed: () async {
                          if (tempStart != null && tempEnd != null) {
                            setState(() {
                              startDate = tempStart;
                              endDate = tempEnd;
                            });
                            await _fetchDeclineRequests();
                          }

                          if (!ctx.mounted) return; // ✅ guard the dialog context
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
          ? const Center(child: CircularProgressIndicator())
          : declineRequests.isEmpty
              ? const Center(child: Text('No decline requests found'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: declineRequests.length,
                  itemBuilder: (ctx, i) {
                    final r = declineRequests[i];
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
                          r['first_name'] ?? '',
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
                            Text('Product Name: ${r['product_name'] ?? ''}'),
                            Text('Expected Qty: ${r['expected_qty']}'),
                            Text('Available Qty: ${r['available_qty']}'),
                            Text('Date: $date'),
                            Text('Comments: ${r['comment'] ?? ''}'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
