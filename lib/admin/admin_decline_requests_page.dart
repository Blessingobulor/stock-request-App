import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class AdminDeclineRequestsPage extends StatefulWidget {
  const AdminDeclineRequestsPage({super.key});

  @override
  State<AdminDeclineRequestsPage> createState() =>
      _AdminDeclineRequestsPageState();
}

class _AdminDeclineRequestsPageState extends State<AdminDeclineRequestsPage> {
  final SupabaseClient supabase = Supabase.instance.client;
  List<dynamic> declinedRequests = [];
  List<dynamic> filteredRequests = [];
  String searchName = '';
  DateTime? selectedDate;
  bool isLoading = true;

  // Toggle between grouping by branch or date
  bool groupByBranch = true;

  @override
  void initState() {
    super.initState();
    fetchDeclinedRequests();
  }

  Future<void> fetchDeclinedRequests() async {
    try {
      final response = await supabase
          .from('decline_requests')
          .select()
          .order('created_at', ascending: false);

      setState(() {
        declinedRequests = response;
        applyFilters();
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching declined requests: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  void applyFilters() {
    setState(() {
      filteredRequests = declinedRequests.where((request) {
        final nameMatch = request['first_name']
            .toString()
            .toLowerCase()
            .contains(searchName.toLowerCase());

        final dateMatch =
            selectedDate == null ||
            DateFormat(
                  'yyyy-MM-dd',
                ).format(DateTime.parse(request['created_at'])) ==
                DateFormat('yyyy-MM-dd').format(selectedDate!);

        return nameMatch && dateMatch;
      }).toList();
    });
  }

  Future<void> generatePDF() async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text('Declined Requests', style: pw.TextStyle(fontSize: 24)),
          pw.SizedBox(height: 20),
          ...filteredRequests.map((req) {
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Text(
                'Branch: ${req['first_name']} | Product: ${req['product_name']} | '
                'Available: ${req['available_qty']} | Expected: ${req['expected_qty']} | '
                'Date: ${req['created_at']} | Comments: ${req['comment'] ?? 'No comment'}',
              ),
            );
          }),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  Future<void> pickFilterDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      selectedDate = date;
      applyFilters();
    }
  }

  // Group data by either branch name or date string
  Map<String, List<dynamic>> groupRequests() {
    Map<String, List<dynamic>> grouped = {};
    for (var req in filteredRequests) {
      String key = groupByBranch
          ? req['first_name']
          : DateFormat('yyyy-MM-dd').format(DateTime.parse(req['created_at']));
      grouped.putIfAbsent(key, () => []).add(req);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final grouped = groupRequests();

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),

            // 🔢 Total Count of Declined Requests
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'Total Declined Requests: ${filteredRequests.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),

            // 🔍 Search Field
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search by branch name',
                  filled: true,
                  fillColor: Colors.grey[200],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: (val) {
                  searchName = val;
                  applyFilters();
                },
              ),
            ),

            const SizedBox(height: 10),

            // 📦 Grouped Expansion View
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredRequests.isEmpty
                      ? const Center(child: Text('No declined requests found.'))
                      : ListView(
                          children: grouped.entries.map((entry) {
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                              child: ExpansionTile(
                                title: Text(
                                  entry.key,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                children: entry.value.map((request) {
                                  final formattedDate = DateFormat(
                                    'yyyy-MM-dd – hh:mm a',
                                  ).format(DateTime.parse(request['created_at']));
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            'Product: ${request['product_name']}'),
                                        Text(
                                          'Available Quantity: ${request['available_qty']}',
                                        ),
                                        Text(
                                          'Expected Quantity: ${request['expected_qty']}',
                                        ),
                                        Text('Date: $formattedDate'),
                                        Text(
                                            'Comments: ${request['comment'] ?? 'No comment'}'),
                                        const Divider(),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            );
                          }).toList(),
                        ),
            ),
          ],
        ),

        // 📎 Floating Action Buttons
        Positioned(
          bottom: 16,
          right: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FloatingActionButton.extended(
                onPressed: generatePDF,
                icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
                label: const Text(
                  'Export PDF',
                  style: TextStyle(color: Colors.white),
                ),
                backgroundColor: Colors.teal,
              ),
              const SizedBox(height: 12),
              FloatingActionButton.extended(
                onPressed: pickFilterDate,
                icon: const Icon(Icons.date_range, color: Colors.white),
                label: const Text(
                  'Pick Date',
                  style: TextStyle(color: Colors.white),
                ),
                backgroundColor: Colors.teal,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
