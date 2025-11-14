// lib/main.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const SplitApp());
}

class SplitApp extends StatelessWidget {
  const SplitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '割り勘アプリ',
      theme: ThemeData(primarySwatch: Colors.indigo, fontFamily: 'NotoSansJP'),
      home: const HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class Member {
  final String name;
  Member(this.name);
}

class MenuItem {
  final String name;
  final int price;
  final List<int> eaterIndexes;
  final int payerIndex;

  MenuItem({
    required this.name,
    required this.price,
    required this.eaterIndexes,
    required this.payerIndex,
  });
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<Member> members = [];
  final List<MenuItem> items = [];
  final TextEditingController _memberController = TextEditingController();

  @override
  void dispose() {
    _memberController.dispose();
    super.dispose();
  }

  void addMember(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (members.any((m) => m.name == trimmed)) return;

    setState(() {
      members.add(Member(trimmed));
      _memberController.clear();
    });
  }

  void removeMember(int index) {
    if (index < 0 || index >= members.length) return;
    setState(() {
      members.removeAt(index);
    });
  }

  void _showAddMenuDialog() {
    if (members.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('まずはメンバーを追加してください')));
      return;
    }

    List<bool> eatersChecked = List.generate(members.length, (_) => false);
    int? payerIndex;

    final nameController = TextEditingController();
    final priceController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('メニューを追加'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: '品名（例：唐揚げ）'),
                    ),
                    TextField(
                      controller: priceController,
                      decoration: const InputDecoration(labelText: '価格（円）'),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '誰が食べたか選択',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Column(
                      children:
                          members.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final member = entry.value;
                            return CheckboxListTile(
                              title: Text(member.name),
                              value: eatersChecked[idx],
                              onChanged: (v) {
                                setStateDialog(() {
                                  eatersChecked[idx] = v ?? false;
                                });
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 12),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '誰が支払うか',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Column(
                      children: List.generate(
                        members.length,
                        (idx) => RadioListTile<int>(
                          title: Text(members[idx].name),
                          value: idx,
                          groupValue: payerIndex,
                          onChanged: (v) {
                            setStateDialog(() {
                              payerIndex = v;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('キャンセル'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    final price = int.tryParse(priceController.text) ?? 0;
                    final selected = <int>[];
                    for (var i = 0; i < eatersChecked.length; i++) {
                      if (eatersChecked[i]) selected.add(i);
                    }

                    if (name.isEmpty ||
                        price <= 0 ||
                        selected.isEmpty ||
                        payerIndex == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('全ての項目を正しく入力してください')),
                      );
                      return;
                    }

                    setState(() {
                      items.add(
                        MenuItem(
                          name: name,
                          price: price,
                          eaterIndexes: selected,
                          payerIndex: payerIndex!,
                        ),
                      );
                    });

                    Navigator.of(context).pop();
                  },
                  child: const Text('追加'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Map<String, int> calculateResult() {
    final result = {for (var m in members) m.name: 0};

    for (var item in items) {
      final n = item.eaterIndexes.length;
      if (n == 0) continue;

      final base = item.price ~/ n;
      var remainder = item.price % n;

      for (var i = 0; i < n; i++) {
        final eaterIdx = item.eaterIndexes[i];
        final add = base + (remainder > 0 ? 1 : 0);
        result[members[eaterIdx].name] = result[members[eaterIdx].name]! + add;
        if (remainder > 0) remainder--;
      }

      final payer = members[item.payerIndex].name;
      result[payer] = result[payer]! - item.price;
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('割り勘アプリ')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _memberController,
                            decoration: const InputDecoration(
                              hintText: '名前を入力（例：太郎）',
                            ),
                            onSubmitted: addMember,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => addMember(_memberController.text),
                          child: const Text('追加'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'メンバー',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 72,
                      child:
                          members.isEmpty
                              ? const Center(child: Text('まだメンバーがいません'))
                              : ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: members.length,
                                itemBuilder: (context, idx) {
                                  final m = members[idx];
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8.0),
                                    child: Chip(
                                      label: Text(m.name),
                                      onDeleted: () => removeMember(idx),
                                    ),
                                  );
                                },
                              ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _showAddMenuDialog,
              icon: const Icon(Icons.restaurant_menu),
              label: const Text('メニュー追加'),
            ),
            const SizedBox(height: 12),
            Expanded(
              child:
                  items.isEmpty
                      ? const Center(child: Text('まだメニューが追加されていません'))
                      : ListView.builder(
                        itemCount: items.length,
                        itemBuilder: (context, idx) {
                          final item = items[idx];
                          final eaterNames = item.eaterIndexes
                              .map((i) => members[i].name)
                              .join(', ');
                          final payerName = members[item.payerIndex].name;
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              title: Text('${item.name} - ${item.price}円'),
                              subtitle: Text(
                                '食べた人: $eaterNames\n支払: $payerName',
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  setState(() {
                                    items.removeAt(idx);
                                  });
                                },
                              ),
                            ),
                          );
                        },
                      ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                if (items.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('まずはメニューを追加してください')),
                  );
                  return;
                }

                final res = calculateResult();
                final resultText = res.entries
                    .map((e) => '${e.key}: ${e.value}円')
                    .join('\n');

                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: const Text('割り勘結果'),
                      content: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children:
                                  res.entries.map((e) {
                                    final color =
                                        e.value >= 0
                                            ? Colors.green
                                            : Colors.red;
                                    final text =
                                        e.value >= 0
                                            ? '受取：${e.value}円'
                                            : '支払：${-e.value}円';
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      child: Text(
                                        '${e.key} → $text',
                                        style: TextStyle(
                                          color: color,
                                          fontSize: 16,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 24),
                            const Divider(),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 250,
                              child: PieChart(
                                PieChartData(
                                  sections:
                                      res.entries.map((e) {
                                        final value = e.value.abs().toDouble();
                                        return PieChartSectionData(
                                          value: value,
                                          title: e.key,
                                          radius: 70,
                                          titleStyle: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        );
                                      }).toList(),
                                  sectionsSpace: 2,
                                  centerSpaceRadius: 40,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('閉じる'),
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.share),
                          label: const Text('共有'),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: resultText));
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('結果をコピーしました！')),
                            );
                          },
                        ),
                      ],
                    );
                  },
                );
              },
              icon: const Icon(Icons.calculate),
              label: const Text('割り勘計算（テキスト＋円グラフ＋共有）'),
            ),
          ],
        ),
      ),
    );
  }
}
