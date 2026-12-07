import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/wallet_entry.dart';
import '../services/auth_service.dart';
import '../services/subscription_service.dart';
import '../services/voice_service.dart';
import '../services/wallet_store.dart';

String rupees(double n) {
  return NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  ).format(n);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    this.localMode = false,
  });

  final WalletStore store;
  final bool localMode;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;

  final _billing = SubscriptionService();

  bool premium = false;
  String billingMessage = 'Premium ₹99/month';

  @override
  void initState() {
    super.initState();

    _billing.initialize(
      onEntitlementChanged: (value) {
        if (mounted) {
          setState(() {
            premium = value;
          });
        }
      },
      onMessage: (message) {
        if (mounted) {
          setState(() {
            billingMessage = message;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _billing.dispose();
    super.dispose();
  }

  Future<void> addEntry([WalletEntry? old]) async {
    await showDialog<void>(
      context: context,
      builder: (_) => EntryDialog(
        store: widget.store,
        old: old,
        premium: premium,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(
        store: widget.store,
        onAdd: () => addEntry(),
      ),
      TransactionsPage(
        store: widget.store,
        onEdit: addEntry,
      ),
      BudgetPage(
        store: widget.store,
      ),
      PremiumPage(
        service: _billing,
        premium: premium,
        message: billingMessage,
        onRestore: () async {
          await _billing.restore();
        },
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Student Wallet AI',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (!widget.localMode)
            IconButton(
              tooltip: 'Sign out',
              onPressed: () => AuthService().signOut(),
              icon: const Icon(Icons.logout),
            ),
          IconButton(
            onPressed: () => addEntry(),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) {
          setState(() {
            tab = value;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'Records',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            label: 'Budget',
          ),
          NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            label: 'Premium',
          ),
        ],
      ),
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              onPressed: () => addEntry(),
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            )
          : null,
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.store,
    required this.onAdd,
  });

  final WalletStore store;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final spent = store.thisMonthExpenses;

        final ratio = store.monthlyBudget <= 0
            ? 0.0
            : (spent / store.monthlyBudget).clamp(0.0, 1.0);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF6254D9),
                    Color(0xFF8D7EF0),
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Available balance',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    rupees(store.balance),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          'Income',
                          rupees(store.income),
                          Icons.south_west,
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          'Expenses',
                          rupees(store.expenses),
                          Icons.north_east,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'This month budget',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      '${rupees(spent)} spent of ${rupees(store.monthlyBudget)}',
                    ),
                    const SizedBox(height: 9),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 9,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${rupees((store.monthlyBudget - spent).clamp(0, double.infinity))} remaining',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Recent transactions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (store.entries.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No records yet. Tap Add to start.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              ...store.entries.take(6).map(
                (entry) => EntryTile(
                  entry: entry,
                  onEdit: () => showEntryDialog(
                    context,
                    store,
                    entry,
                  ),
                  onDelete: () => store.remove(entry.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(
    this.label,
    this.value,
    this.icon,
  );

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white70),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({
    super.key,
    required this.store,
    required this.onEdit,
  });

  final WalletStore store;
  final ValueChanged<WalletEntry?> onEdit;

  @override
  State<TransactionsPage> createState() =>
      _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  String filter = 'All';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final rows = widget.store.entries.where((entry) {
          return filter == 'All' || entry.type == filter;
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'All',
                    label: Text('All'),
                  ),
                  ButtonSegment(
                    value: 'Income',
                    label: Text('Income'),
                  ),
                  ButtonSegment(
                    value: 'Expense',
                    label: Text('Expense'),
                  ),
                ],
                selected: {filter},
                onSelectionChanged: (selection) {
                  setState(() {
                    filter = selection.first;
                  });
                },
              ),
            ),
            Expanded(
              child: rows.isEmpty
                  ? const Center(child: Text('No transactions'))
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: rows.map((entry) {
                        return EntryTile(
                          entry: entry,
                          onEdit: () => widget.onEdit(entry),
                          onDelete: () {
                            widget.store.remove(entry.id);
                          },
                        );
                      }).toList(),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  final WalletEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isIncome = entry.type == 'Income';

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            isIncome ? Icons.south_west : Icons.north_east,
          ),
        ),
        title: Text(
          entry.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${entry.category} • ${DateFormat('dd MMM yyyy').format(entry.date)}\n${entry.payment}',
          maxLines: 2,
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              onEdit();
            } else {
              onDelete();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'edit',
              child: Text('Edit'),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Text('Delete'),
            ),
          ],
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${rupees(entry.amount)}',
                style: TextStyle(
                  color: isIncome ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Icon(Icons.more_vert, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

void showEntryDialog(
  BuildContext context,
  WalletStore store,
  WalletEntry entry,
) {
  showDialog<void>(
    context: context,
    builder: (_) => EntryDialog(
      store: store,
      old: entry,
    ),
  );
}

class EntryDialog extends StatefulWidget {
  const EntryDialog({
    super.key,
    required this.store,
    this.old,
    this.premium = false,
  });

  final WalletStore store;
  final WalletEntry? old;
  final bool premium;

  @override
  State<EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<EntryDialog> {
  final formKey = GlobalKey<FormState>();

  late final title = TextEditingController(
    text: widget.old?.title ?? '',
  );

  late final amount = TextEditingController(
    text: widget.old?.amount.toString() ?? '',
  );

  late final note = TextEditingController(
    text: widget.old?.note ?? '',
  );

  late String type = widget.old?.type ?? 'Expense';
  late String category = widget.old?.category ?? 'Food';
  late String payment = widget.old?.payment ?? 'UPI';
  late DateTime date = widget.old?.date ?? DateTime.now();

  final voice = VoiceService();

  bool listening = false;

  final expenseCats = [
    'Food',
    'Transport',
    'Rent',
    'Fees',
    'Books',
    'Shopping',
    'Health',
    'Entertainment',
    'Subscriptions',
    'Other',
  ];

  final incomeCats = [
    'Pocket Money',
    'Part-time Job',
    'Scholarship',
    'Gift',
    'Salary',
    'Other',
  ];

  @override
  void dispose() {
    title.dispose();
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  String suggestCategory(String text) {
    final s = text.toLowerCase();

    if (['food', 'lunch', 'dinner', 'snack', 'coffee']
        .any(s.contains)) {
      return 'Food';
    }

    if (['bus', 'train', 'cab', 'metro', 'fuel']
        .any(s.contains)) {
      return 'Transport';
    }

    if (['book', 'notebook', 'pen', 'stationery']
        .any(s.contains)) {
      return 'Books';
    }

    if (['fee', 'tuition', 'college'].any(s.contains)) {
      return 'Fees';
    }

    return 'Other';
  }

  Future<void> startVoice() async {
    final ok = await voice.initialize();

    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Speech recognition is unavailable.'),
          ),
        );
      }
      return;
    }

    setState(() {
      listening = true;
    });

    await voice.listen(
      onWords: (words) {
        final match = RegExp(
          r'(\d+(?:\.\d{1,2})?)',
        ).firstMatch(words);

        setState(() {
          title.text = words;

          if (match != null) {
            amount.text = match.group(1)!;
          }

          category = suggestCategory(words);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cats = type == 'Expense'
        ? expenseCats
        : incomeCats;

    if (!cats.contains(category)) {
      category = cats.first;
    }

    return AlertDialog(
      title: Text(
        widget.old == null
            ? 'Add transaction'
            : 'Edit transaction',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'Expense',
                    label: Text('Expense'),
                  ),
                  ButtonSegment(
                    value: 'Income',
                    label: Text('Income'),
                  ),
                ],
                selected: {type},
                onSelectionChanged: (selection) {
                  setState(() {
                    type = selection.first;
                  });
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: title,
                decoration: const InputDecoration(
                  labelText: 'Description *',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter description';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: amount,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount *',
                  prefixText: '₹ ',
                ),
                validator: (value) {
                  final n = double.tryParse(value ?? '');

                  if (n == null || !n.isFinite || n <= 0) {
                    return 'Enter a positive amount';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                ),
                items: cats.map((value) {
                  return DropdownMenuItem(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    category = value ?? cats.first;
                  });
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: payment,
                decoration: const InputDecoration(
                  labelText: 'Payment method',
                ),
                items: [
                  'Cash',
                  'UPI',
                  'Debit Card',
                  'Credit Card',
                  'Bank Transfer',
                  'Other',
                ].map((value) {
                  return DropdownMenuItem(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    payment = value ?? 'Cash';
                  });
                },
              ),
              TextField(
                controller: note,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final selectedDate = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );

                  if (selectedDate != null) {
                    setState(() {
                      date = selectedDate;
                    });
                  }
                },
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  DateFormat('dd MMM yyyy').format(date),
                ),
              ),
              OutlinedButton.icon(
                onPressed: listening
                    ? () async {
                        await voice.stop();
                        setState(() {
                          listening = false;
                        });
                      }
                    : startVoice,
                icon: Icon(
                  listening ? Icons.stop : Icons.mic,
                ),
                label: Text(
                  listening
                      ? 'Stop voice input'
                      : 'Voice entry',
                ),
              ),
              const Text(
                'Voice entry fills a draft; check the amount before saving.',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.black54,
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
        FilledButton(
          onPressed: save,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    await widget.store.upsert(
      WalletEntry(
        id: widget.old?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: title.text.trim(),
        amount: double.parse(amount.text.trim()),
        category: category,
        type: type,
        date: date,
        payment: payment,
        note: note.text.trim(),
      ),
    );

    if (mounted) {
      Navigator.pop(context);
    }
  }
}

class BudgetPage extends StatefulWidget {
  const BudgetPage({
    super.key,
    required this.store,
  });

  final WalletStore store;

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  late final budget = TextEditingController(
    text: widget.store.monthlyBudget.toStringAsFixed(0),
  );

  late final goal = TextEditingController(
    text: widget.store.savingsGoal.toStringAsFixed(0),
  );

  @override
  void dispose() {
    budget.dispose();
    goal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Text(
                      'Spent this month: '
                      '${rupees(widget.store.thisMonthExpenses)}',
                    ),
                    TextField(
                      controller: budget,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Monthly budget (₹)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Recorded balance: '
                      '${rupees(widget.store.balance)}',
                    ),
                    TextField(
                      controller: goal,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Savings target (₹)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        final b = double.tryParse(budget.text);
                        final g = double.tryParse(goal.text);

                        if (b == null ||
                            g == null ||
                            b < 0 ||
                            g < 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Enter valid amounts'),
                            ),
                          );
                          return;
                        }

                        await widget.store.setTargets(b, g);

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Targets saved'),
                            ),
                          );
                        }
                      },
                      child: const Text('Save budget and goal'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class PremiumPage extends StatelessWidget {
  const PremiumPage({
    super.key,
    required this.service,
    required this.premium,
    required this.message,
    required this.onRestore,
  });

  final SubscriptionService service;
  final bool premium;
  final String message;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(
          Icons.workspace_premium,
          size: 64,
          color: Color(0xFF6254D9),
        ),
        const Text(
          'Student Wallet Premium',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '₹99 / month',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Premium plan',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  '• Enhanced spending insights\n'
                  '• Monthly and category summaries\n'
                  '• Export-ready transaction history\n'
                  '• Smart description and category suggestions\n'
                  '• Voice transaction entry',
                ),
              ],
            ),
          ),
        ),
        Text(
          premium
              ? 'Premium purchase detected on this device.'
              : message,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: premium
              ? null
              : () async {
                  try {
                    await service.buyPremium();
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString())),
                      );
                    }
                  }
                },
          child: const Text('Subscribe for ₹99/month'),
        ),
        TextButton(
          onPressed: onRestore,
          child: const Text('Restore purchases'),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Text(
            'Before launch: create the monthly subscription product '
            'premium_monthly_99 in Google Play Console, set its price '
            'to ₹99, and implement server-side purchase-token '
            'verification. The app does not unlock paid access from '
            'a local switch.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
        ),
      ],
    );
  }
}
