import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/asset.dart';
import '../providers/asset_providers.dart';

class GuestLookupScreen extends ConsumerStatefulWidget {
  const GuestLookupScreen({super.key});

  @override
  ConsumerState<GuestLookupScreen> createState() => _GuestLookupScreenState();
}

class _GuestLookupScreenState extends ConsumerState<GuestLookupScreen> {
  final _searchController = TextEditingController();
  Asset? _foundAsset;
  bool _isLoading = false;
  String? _error;

  Future<void> _searchAsset() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _foundAsset = null;
    });

    try {
      // In a real app, we might have a specific public endpoint.
      // Here we reuse getAssets but filter manually for demo purposes.
      // Ideally, we'd have getAssetByPublicId(id).
      final assets = await ref.read(assetRepositoryProvider).getAssets();
      try {
        final asset = assets.firstWhere(
          (a) => a.id == query || a.uiaNumber == query || a.serialNumber == query,
        );
        setState(() {
          _foundAsset = asset;
        });
      } catch (e) {
        setState(() {
          _error = 'Asset not found';
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error searching for asset';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Public Asset Lookup'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Icon(Icons.qr_code_scanner, size: 48, color: Colors.blue),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        labelText: 'Enter Asset ID / UIA / Serial',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.search),
                          onPressed: _searchAsset,
                        ),
                      ),
                      onSubmitted: (_) => _searchAsset(),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _isLoading ? null : _searchAsset,
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Lookup Asset'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 16)),
            if (_foundAsset != null)
              Expanded(
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            _foundAsset!.imageUrl,
                            height: 150,
                            width: 150,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.image_not_supported, size: 100, color: Colors.grey),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _PublicDetailRow(label: 'Asset Name', value: _foundAsset!.name),
                      _PublicDetailRow(label: 'UIA Number', value: _foundAsset!.uiaNumber),
                      _PublicDetailRow(label: 'Status', value: _foundAsset!.status.name.toUpperCase()),
                      const Divider(),
                      const Text(
                        'If you found this asset, please return it to the nearest facility.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PublicDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _PublicDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }
}
