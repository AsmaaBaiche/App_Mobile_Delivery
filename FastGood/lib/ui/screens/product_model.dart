class Product {
  final String id;
  final String businessId;
  final String name;
  final String description;
  final double price;
  final String? imageUrl;

  Product({
    required this.id,
    required this.businessId,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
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
      imageUrl: json['image_url'],
    );
  }
}

class SubCategory {
  final String id;
  final String name;
  final String businessCategoryId;

  SubCategory({
    required this.id,
    required this.name,
    required this.businessCategoryId,
  });

  factory SubCategory.fromJson(Map<String, dynamic> json) {
    return SubCategory(
      id: json['product_category_id'] ?? json['\$id'] ?? '',
      name: json['name'] ?? 'Sous-catégorie sans nom',
      businessCategoryId: json['business_category_id'] ?? '',
    );
  }
}
