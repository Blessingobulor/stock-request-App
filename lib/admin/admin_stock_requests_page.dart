import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminStockRequestsPage extends StatefulWidget {
  const AdminStockRequestsPage({super.key});

  @override
  State<AdminStockRequestsPage> createState() => _AdminStockRequestsPageState();
}

class _AdminStockRequestsPageState extends State<AdminStockRequestsPage> {
  final SupabaseClient supabase = Supabase.instance.client;

  Map<String, List<dynamic>> groupedRequests = {};
  List<String> branchNames = [];
  List<bool> expandedList = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchStockRequests();
  }

  // Fetch stock requests and group them by branch name
  Future<void> fetchStockRequests() async {
    try {
      final response = await supabase
          .from('stock_requests')
          .select()
          .order('created_at', ascending: false);

      Map<String, List<dynamic>> grouped = {};

      for (var request in response) {
        final branchName = request['first_name'];
        if (!grouped.containsKey(branchName)) {
          grouped[branchName] = [];
        }
        grouped[branchName]!.add(request);
      }

      if (mounted) {
        setState(() {
          groupedRequests = grouped;
          branchNames = grouped.keys.toList();
          expandedList = List.generate(branchNames.length, (_) => false);
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching stock requests: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : groupedRequests.isEmpty
                ? const Center(
                    child: Text(
                      'No stock requests available.\nRequests all approved.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    itemCount: branchNames.length,
                    itemBuilder: (context, index) {
                      final branch = branchNames[index];
                      final requests = groupedRequests[branch]!;
                      final isExpanded = expandedList[index];

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              title: Text(
                                branch,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              trailing: Icon(
                                isExpanded
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                color: Colors.deepPurple,
                              ),
                              onTap: () {
                                setState(() {
                                  expandedList[index] = !expandedList[index];
                                });
                              },
                            ),
                            if (isExpanded)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: Column(
                                  children: requests.map((request) {
                                    final formattedDate = DateFormat('yyyy-MM-dd')
                                        .format(DateTime.parse(request['created_at']));
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Product: ${request['product_name']}',
                                          style: const TextStyle(fontSize: 15),
                                        ),
                                        const SizedBox(height: 4), 
                                        Text(
                                          'Date: $formattedDate',
                                          style: const TextStyle(fontSize: 15),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Available Qty: ${request['available_qty']}',
                                          style: const TextStyle(
                                              color: Colors.teal, fontSize: 15),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Expected Qty: ${request['expected_qty']}',
                                          style: const TextStyle(
                                              color: Colors.deepPurple, fontSize: 15),
                                        ),
                                        const Divider(),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
