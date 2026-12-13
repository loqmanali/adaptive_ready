import 'package:adaptive_ready/adaptive_ready.dart';
// Material from the SDK, so the example also runs on Flutter 3.24.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

// spec: AR-SKL-03

void main() => runApp(const ExampleApp());

/// Two tabs: a list with its detail, and a form. [tab] and [item] choose what
/// is open first, so tests can reach every screen.
class ExampleApp extends StatefulWidget {
  const ExampleApp({this.tab = 0, this.item, super.key});

  final int tab;
  final int? item;

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  late final _tab = ValueNotifier<int>(widget.tab);
  late final _item = ValueNotifier<int?>(widget.item);

  @override
  void dispose() {
    _tab.dispose();
    _item.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OrientationPolicy(
        child: MaterialApp(home: _Shell(tab: _tab, item: _item)),
      );
}

class _Shell extends StatelessWidget {
  const _Shell({required this.tab, required this.item});

  final ValueNotifier<int> tab;
  final ValueNotifier<int?> item;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: tab,
        builder: (context, selected, _) => Scaffold(
          bottomNavigationBar: isLargeWindow(context)
              ? null
              : NavigationBar(
                  selectedIndex: selected,
                  onDestinationSelected: (index) => tab.value = index,
                  destinations: const [
                    NavigationDestination(
                        icon: Icon(Icons.list), label: 'Items'),
                    NavigationDestination(
                        icon: Icon(Icons.edit), label: 'Form'),
                  ],
                ),
          body: AdaptiveSideRail(
            rail: NavigationRail(
              selectedIndex: selected,
              onDestinationSelected: (index) => tab.value = index,
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.list),
                  label: Text('Items'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.edit),
                  label: Text('Form'),
                ),
              ],
            ),
            child: SafeArea(
              child: IndexedStack(
                index: selected,
                children: [_ItemsPage(item: item), const _FormPage()],
              ),
            ),
          ),
        ),
      );
}

class _ItemsPage extends StatelessWidget {
  const _ItemsPage({required this.item});

  final ValueNotifier<int?> item;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int?>(
        valueListenable: item,
        builder: (context, selected, _) => PopScope(
          canPop: selected == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) item.value = null;
          },
          child: TwoPane(
            list: _ItemList(item: item),
            detail: selected == null
                ? null
                : _ItemDetail(
                    key: ValueKey(selected),
                    number: selected,
                    onClose: () => item.value = null,
                  ),
            placeholder: const Center(child: Text('Pick an item')),
          ),
        ),
      );
}

class _ItemList extends StatelessWidget {
  const _ItemList({required this.item});

  final ValueNotifier<int?> item;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          const Padding(
            padding: EdgeInsetsDirectional.all(16),
            child: TextField(
              decoration: InputDecoration(labelText: 'Search'),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: 40,
              itemBuilder: (context, index) => ListTile(
                title: Text('Item $index'),
                onTap: () => item.value = index,
              ),
            ),
          ),
        ],
      );
}

class _ItemDetail extends StatelessWidget {
  const _ItemDetail({required this.number, required this.onClose, super.key});

  final int number;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: ContentWidth(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Item $number',
                    style: Theme.of(context).textTheme.headlineSmall),
                const TextField(
                  decoration: InputDecoration(labelText: 'Note'),
                ),
                TextButton(onPressed: onClose, child: const Text('Close')),
              ],
            ),
          ),
        ),
      );
}

class _FormPage extends StatelessWidget {
  const _FormPage();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: ContentWidth(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final label in const ['Name', 'Email', 'Phone'])
                  TextField(decoration: InputDecoration(labelText: label)),
                const SizedBox(height: 16),
                FilledButton(onPressed: () {}, child: const Text('Save')),
              ],
            ),
          ),
        ),
      );
}
