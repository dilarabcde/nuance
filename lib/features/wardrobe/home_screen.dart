import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuance'),
        centerTitle: true,
      ),
      body: const Center(
        child: Text(
          'Gardırobum',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}