import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart'; // For PdfPageFormat, PdfColors
import 'package:printing/printing.dart';

class BranchDashboard extends StatefulWidget {
  const BranchDashboard({super.key});

  @override
  State<BranchDashboard> createState() => _BranchDashboardState();
}

class _BranchDashboardState extends State<BranchDashboard> {
  final SupabaseClient supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  List<Map<String, dynamic>> productEntries = [
    {
      'product_name': '',
      'available_qty': 0,
      'expected_qty': 0,
      'controller': TextEditingController(),
    },
  ];

  bool isSubmitting = false;
  bool isLoading = true;
  List<dynamic> stockRequests = [];
  DateTime? filterDate;

  String get firstName =>
      supabase.auth.currentUser?.userMetadata?['full_name']?.split(' ')[0] ??
      '';

  String get role =>
      supabase.auth.currentUser?.userMetadata?['role'] ?? 'Branch';

  String get userId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    fetchStockRequests();
  }

  Future<void> fetchStockRequests() async {
    setState(() => isLoading = true);

    final response = await supabase
        .from('stock_requests')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    if (filterDate != null) {
      response.retainWhere((r) {
        final date = DateTime.parse(r['created_at']);
        return date.year == filterDate!.year &&
            date.month == filterDate!.month &&
            date.day == filterDate!.day;
      });
    }

    if (mounted) {
      setState(() {
        stockRequests = response;
        isLoading = false;
      });
    }
  }

  Future<void> createStockRequest() async {
    if (_formKey.currentState!.validate()) {
      setState(() => isSubmitting = true);
      try {
        for (final entry in productEntries) {
          await supabase.from('stock_requests').insert({
            'product_name': entry['product_name'],
            'available_qty': entry['available_qty'],
            'expected_qty': entry['expected_qty'],
            'user_id': userId,
            'first_name': firstName,
          });
        }

        for (final entry in productEntries) {
          final controller = entry['controller'] as TextEditingController?;
          controller?.dispose();
        }

        productEntries = [
          {
            'product_name': '',
            'available_qty': 0,
            'expected_qty': 0,
            'controller': TextEditingController(),
          },
        ];

        if (mounted) {
          Navigator.pop(context);
          fetchStockRequests();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  Future<List<String>> fetchProductSuggestions(String pattern) async {
    final response = await supabase
        .from('products')
        .select('product_name')
        .ilike('product_name', '%$pattern%');

    return response
        .map<String>((item) => item['product_name'] as String)
        .toList();
  }

  void openCreateRequestDialog() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),

          title: const Text('Create New Request'),
          content: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...productEntries.asMap().entries.map((entry) {
                    final index = entry.key;
                    final data = entry.value;
                    final controller =
                        data['controller'] as TextEditingController;

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            TypeAheadFormField<String>(
                              textFieldConfiguration: TextFieldConfiguration(
                                controller: controller,
                                decoration: const InputDecoration(
                                  labelText: 'Product Name',
                                ),
                                onChanged: (val) => data['product_name'] = val,
                              ),
                              suggestionsCallback: fetchProductSuggestions,
                              itemBuilder: (context, suggestion) =>
                                  ListTile(title: Text(suggestion)),
                              onSuggestionSelected: (suggestion) {
                                setStateDialog(() {
                                  controller.text = suggestion;
                                  data['product_name'] = suggestion;
                                });
                              },
                              validator: (val) =>
                                  val!.isEmpty ? 'Enter product name' : null,
                            ),
                            TextFormField(
                              decoration: const InputDecoration(
                                labelText: 'Available Quantity',
                              ),
                              keyboardType: TextInputType.number,
                              onChanged: (val) => data['available_qty'] =
                                  int.tryParse(val) ?? 0,
                              validator: (val) => val!.isEmpty
                                  ? 'Enter available quantity'
                                  : null,
                            ),
                            TextFormField(
                              decoration: const InputDecoration(
                                labelText: 'Expected Quantity',
                              ),
                              keyboardType: TextInputType.number,
                              onChanged: (val) =>
                                  data['expected_qty'] = int.tryParse(val) ?? 0,
                              validator: (val) => val!.isEmpty
                                  ? 'Enter expected quantity'
                                  : null,
                            ),
                            if (productEntries.length > 1)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () {
                                    setStateDialog(() {
                                      final controller =
                                          data['controller']
                                              as TextEditingController?;
                                      controller?.dispose();
                                      productEntries.removeAt(index);
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.remove_circle,
                                    color: Colors.red,
                                  ),
                                  label: const Text(
                                    'Remove',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        setStateDialog(() {
                          productEntries.add({
                            'product_name': '',
                            'available_qty': 0,
                            'expected_qty': 0,
                            'controller': TextEditingController(),
                          });
                        });
                      },
                      icon: const Icon(Icons.add_circle, color: Colors.green),
                      label: const Text(
                        'Add More',
                        style: TextStyle(color: Colors.green),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSubmitting ? null : createStockRequest,
              child: isSubmitting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await supabase.auth.signOut();
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    }
  }

  Future<void> exportPdf() async {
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
                  '$firstName Stock Requests',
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
                  // Table Header Row
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Name',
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
                          'Expected Qty',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Available Qty',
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
                  // Table Data Rows
                  ...stockRequests.map(
                    (req) => pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            req['first_name'] ?? '',
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            req['product_name'] ?? '',
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            '${req['expected_qty']}',
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            '${req['available_qty']}',
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(
                            DateFormat.yMMMd().format(
                              DateTime.parse(req['created_at']),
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

    // ✅ Use Printing package to view/share PDF directly
    await Printing.layoutPdf(onLayout: (_) => pdf.save());
  }

  @override
  void dispose() {
    for (final entry in productEntries) {
      final controller = entry['controller'] as TextEditingController?;
      controller?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: SizedBox(
        width: 240,
        child: Drawer(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 40,
                  horizontal: 16,
                ),
                color: Colors.teal,
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person, color: Colors.teal, size: 30),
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
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Stock History'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.verified),
                title: const Text('Approved Requests'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/approvedRequests');
                },
              ),
              ListTile(
                leading: const Icon(Icons.pending_actions),
                title: const Text('Declined Requests'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/declineRequests');
                },
              ),
              const Spacer(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: logout,
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: Text(
          '$firstName stock Request history',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.teal,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: exportPdf,
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () async {
              final selected = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(2023),
                lastDate: DateTime(2100),
              );
              if (selected != null) {
                setState(() => filterDate = selected);
                fetchStockRequests();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              setState(() => filterDate = null);
              fetchStockRequests();
            },
          ),
        ],
      ),
      backgroundColor: Colors.deepPurple.shade50,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : stockRequests.isEmpty
            ? const Center(child: Text('No requests found'))
            : ListView.builder(
                itemCount: stockRequests.length,
                itemBuilder: (context, index) {
                  final req = stockRequests[index];
                  final date = DateFormat.yMMMd().format(
                    DateTime.parse(req['created_at']),
                  );
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req['first_name'] ?? 'Unknown',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.teal,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('Product: ${req['product_name']}'),
                          Text('Available Quantity: ${req['available_qty']}'),
                          Text('Expected Quantity: ${req['expected_qty']}'),
                          Text('Date: $date'),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openCreateRequestDialog,
        icon: const Icon(Icons.add),
        label: const Text('New Request', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.teal,
      ),
    );
  }
}
