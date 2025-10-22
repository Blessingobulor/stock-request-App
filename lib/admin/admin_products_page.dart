import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class AdminProductsPage extends StatefulWidget {
  const AdminProductsPage({super.key});

  @override
  State<AdminProductsPage> createState() => _AdminProductsPageState();
}

class _AdminProductsPageState extends State<AdminProductsPage> {
  final SupabaseClient supabase = Supabase.instance.client;
  final TextEditingController productController = TextEditingController();
  List<dynamic> products = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchProducts(); // Fetch products on page load
  }

  // Fetch all products from Supabase
  Future<void> fetchProducts() async {
    try {
      final response = await supabase
          .from('products')
          .select()
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          products = response;
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching products: $e');
    }
  }

  // Add new product to the Supabase 'products' table
  Future<void> addProduct(String name) async {
    if (name.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product name cannot be empty')),
      );
      return;
    }

    try {
      await supabase.from('products').insert({'product_name': name.trim()});
      if (!mounted) return;
      Navigator.of(context).pop(); // Close the dialog
      productController.clear(); // Clear input field
      await fetchProducts(); // Refresh list
    } catch (e) {
      debugPrint('Error adding product: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  // Delete a product after confirmation
  Future<void> deleteProduct(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Do you want to delete this product?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await supabase.from('products').delete().eq('id', id);
        await fetchProducts(); // Refresh after deletion
      } catch (e) {
        debugPrint('Error deleting product: $e');
      }
    }
  }

  // Show a modal to input and add a new product
  void showAddProductModal() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Add New Product'),
          content: TextField(
            controller: productController,
            decoration: const InputDecoration(
              labelText: 'Product Name',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => addProduct(productController.text),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  // Export the product list to a PDF document
  Future<void> exportProductsToPDF() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Product List', style: pw.TextStyle(fontSize: 24)),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headers: ['#', 'Product Name'],
              data: List.generate(
                products.length,
                (index) => [
                  (index + 1).toString(),
                  products[index]['product_name'] ?? '',
                ],
              ),
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  void dispose() {
    productController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // PDF export button
          FloatingActionButton.extended(
            onPressed: exportProductsToPDF,
            label: const Text('Export PDF'),
            icon: const Icon(Icons.picture_as_pdf),
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
          ),
          const SizedBox(height: 10),
          // Add product button
          FloatingActionButton.extended(
            onPressed: showAddProductModal,
            label: const Text('Add Product'),
            icon: const Icon(Icons.add),
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : products.isEmpty
            ? const Center(child: Text('No products found.'))
            : ListView.builder(
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final product = products[index];
                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: const Icon(
                        Icons.inventory_2,
                        color: Colors.deepPurple,
                      ),
                      title: Text(
                        product['product_name'],
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 16,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => deleteProduct(product['id']),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
