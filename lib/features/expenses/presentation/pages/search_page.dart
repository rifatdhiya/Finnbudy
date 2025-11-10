import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../data/models/transaction_model.dart';
import '../../../../data/repositories/hive_transaction_repository.dart';
import 'package:intl/intl.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  _SearchPageState createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  List<TransactionModel> _allTransactions = [];
  List<TransactionModel> _filteredTransactions = [];

  @override
  void initState() {
    super.initState();
    // Initial load
    final repo = context.read<HiveTransactionRepository>();
    _allTransactions = repo.getListenable().value.values.toList();
    _filteredTransactions = _allTransactions;
    _searchController.addListener(_filterTransactions);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterTransactions);
    _searchController.dispose();
    super.dispose();
  }

  void _filterTransactions() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredTransactions = _allTransactions.where((t) {
        return t.title.toLowerCase().contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cari Transaksi'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari berdasarkan nama...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: const Color(0xFF1A2C33),
              ),
            ),
          ),
          // TODO: Add filter buttons for date range and category here
          Expanded(
            child: _filteredTransactions.isEmpty
                ? const Center(child: Text('Tidak ada transaksi yang cocok.'))
                : ListView.builder(
                    itemCount: _filteredTransactions.length,
                    itemBuilder: (context, index) {
                      final transaction = _filteredTransactions[index];
                      // Using a simplified tile for now. Can be replaced with _TransactionTile
                      return ListTile(
                        title: Text(transaction.title),
                        subtitle: Text(DateFormat('d MMMM y', 'id_ID').format(transaction.date)),
                        trailing: Text(
                          NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(transaction.amount),
                          style: TextStyle(color: transaction.type == TransactionType.income ? Colors.greenAccent : Colors.redAccent),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
