class Product {
  final String id;
  final String businessId;
  final String name;
  final String description;
  final double price;
  final String? imageUrl;
  final bool isDeliverable;

  Product({
    required this.id,
    required this.businessId,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
    required this.isDeliverable,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['product_id'] ?? json['\$id'] ?? '',
      businessId: json['business_id'] ?? '',
      name: json['name'] ?? 'Produit sans nom',
      description: json['description'] ?? '',
      price: (json['price'] is String) 
          ? double.tryParse(json['price']) ?? 0.0 
          : (json['price']?.toDouble() ?? 0.0),
     imageUrl: json['thumbnail'] ?? json['imageUrl'],
      isDeliverable: json['isDeliverable'] ?? false, // Valeur par défaut si absente
    );
  }
}
