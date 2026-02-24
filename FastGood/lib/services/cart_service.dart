import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart';
import '../config/config.dart';

class CartItem {
  final String productId;
  final String name;
  final double price;
  final String imageUrl;
  final int quantity;
  final String addedAt;
  final Map<String, dynamic>? product;

  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.quantity,
    required this.addedAt,
    this.product,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final productDetails = json['productDetails'] as Map<String, dynamic>? ?? {};
    
    return CartItem(
      productId: json['productId'] ?? '',
      name: productDetails['name'] ?? 'Produit inconnu',
      price: ((productDetails['price'] ?? 0) / 100).toDouble(), // Conversion centimes -> euros
      imageUrl: productDetails['thumbnail'] ?? '', // Utilise 'thumbnail' comme dans les logs
      quantity: json['quantity'] ?? 0,
      addedAt: json['addedAt'] ?? '',
      product: productDetails,
    );
  }
}

class CartService {
  static final CartService _instance = CartService._internal();
  factory CartService() => _instance;
  
  CartService._internal() {
    _functions = Functions(_client);
  }

  final Client _client = Client()
      .setEndpoint(Config.appwriteEndpoint)
      .setProject(Config.appwriteProjectId)
      .setSelfSigned(status: true);

  late Functions _functions;

  bool _isSuccessStatus(dynamic status) {
    if (status is int) {
      return status == 200;
    } else if (status is String) {
      return status == '200' || status == 'success';
    }
    return false;
  }

  bool _isClientErrorStatus(dynamic status) {
    if (status is int) {
      return status == 400;
    } else if (status is String) {
      return status == '400';
    }
    return false;
  }

  Future<Map<String, dynamic>> addProduct({
    required String userId,
    required String productId,
    int quantity = 1,
    bool isDeliverySelected = false,
  }) async {
    try {
      Execution result = await _functions.createExecution(
        functionId: "68c4a873002513829528",
        body: json.encode({
          "userId": userId,
          "productId": productId,
          "quantity": quantity,
          "isDeliverySelected": isDeliverySelected,
        }),
        method: ExecutionMethod.pOST,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Add product response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            return {
              'status': '200',
              'message': responseBody['message'] ?? 'Produit ajouté avec succès',
              'data': responseBody['data'],
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': '400',
              'message': responseBody['message'] ?? 'Erreur lors de l\'ajout',
            };
          } else {
            return {
              'status': 'ERROR',
              'message': responseBody['message'] ?? 'Erreur inconnue',
            };
          }
        } else {
          return {
            'status': 'ERROR',
            'message': 'Réponse API invalide',
          };
        }
      } else {
        return {
          'status': 'ERROR',
          'message': 'Échec de l\'exécution de la fonction: ${result.status}',
        };
      }
    } catch (e) {
      print('Error adding product to cart: $e');
      return {
        'status': 'ERROR',
        'message': 'Erreur de connexion: $e',
      };
    }
  }

  Future<Map<String, dynamic>> fetchCart({
    required String userId,
    bool groupByBusiness = true,
  }) async {
    try {
      Execution result = await _functions.createExecution(
        functionId: "68c4a873002513829528",
        body: json.encode({
          "userId": userId,
          "groupByBusiness": groupByBusiness,
        }),
        method: ExecutionMethod.gET,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Fetch cart response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            return {
              'status': '200',
              'message': responseBody['message'] ?? 'Panier récupéré avec succès',
              'data': responseBody['data'],
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': '400',
              'message': responseBody['message'] ?? 'Erreur lors de la récupération',
            };
          } else {
            return {
              'status': 'ERROR',
              'message': responseBody['message'] ?? 'Erreur inconnue',
            };
          }
        } else {
          return {
            'status': 'ERROR',
            'message': 'Réponse API invalide',
          };
        }
      } else {
        return {
          'status': 'ERROR',
          'message': 'Échec de l\'exécution de la fonction: ${result.status}',
        };
      }
    } catch (e) {
      print('Error fetching cart: $e');
      return {
        'status': 'ERROR',
        'message': 'Erreur de connexion: $e',
      };
    }
  }

  Future<Map<String, dynamic>> updateQuantity({
    required String userId,
    required String productId,
    required int quantity,
    bool? isDeliverySelected,
  }) async {
    try {
      Map<String, dynamic> body = {
        "userId": userId,
        "productId": productId,
        "quantity": quantity,
      };
      if (isDeliverySelected != null) {
        body["isDeliverySelected"] = isDeliverySelected;
      }

      Execution result = await _functions.createExecution(
        functionId: "68c4a873002513829528",
        body: json.encode(body),
        method: ExecutionMethod.pUT,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Update quantity response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            return {
              'status': '200',
              'message': responseBody['message'] ?? 'Quantité mise à jour avec succès',
              'data': responseBody['data'],
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': '400',
              'message': responseBody['message'] ?? 'Erreur lors de la mise à jour',
            };
          } else {
            return {
              'status': 'ERROR',
              'message': responseBody['message'] ?? 'Erreur inconnue',
            };
          }
        } else {
          return {
            'status': 'ERROR',
            'message': 'Réponse API invalide',
          };
        }
      } else {
        return {
          'status': 'ERROR',
          'message': 'Échec de l\'exécution de la fonction: ${result.status}',
        };
      }
    } catch (e) {
      print('Error updating quantity: $e');
      return {
        'status': 'ERROR',
        'message': 'Erreur de connexion: $e',
      };
    }
  }

  Future<Map<String, dynamic>> removeItem({
    required String userId,
    String? productId,
    bool clearCart = false,
  }) async {
    try {
      Map<String, dynamic> body = {"userId": userId};
      
      if (clearCart) {
        body["clearCart"] = true;
      } else if (productId != null) {
        body["productId"] = productId;
      }

      Execution result = await _functions.createExecution(
        functionId: "68c4a873002513829528",
        body: json.encode(body),
        method: ExecutionMethod.dELETE,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Remove item response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            return {
              'status': '200',
              'message': responseBody['message'] ?? 'Suppression réussie',
              'data': responseBody['data'],
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': '400',
              'message': responseBody['message'] ?? 'Erreur lors de la suppression',
            };
          } else {
            return {
              'status': 'ERROR',
              'message': responseBody['message'] ?? 'Erreur inconnue',
            };
          }
        } else {
          return {
            'status': 'ERROR',
            'message': 'Réponse API invalide',
          };
        }
      } else {
        return {
          'status': 'ERROR',
          'message': 'Échec de l\'exécution de la fonction: ${result.status}',
        };
      }
    } catch (e) {
      print('Error removing item: $e');
      return {
        'status': 'ERROR',
        'message': 'Erreur de connexion: $e',
      };
    }
  }

  Future<Map<String, dynamic>> createOrder({
    required String userId,
    required String shippingAddress,
    String? customerNotes,
    String? businessId, // Optionnel si nécessaire
  }) async {
    try {
      Map<String, dynamic> body = {
        "userId": userId,
        "shippingAddress": shippingAddress,
      };
      if (customerNotes != null) {
        body["customerNotes"] = customerNotes;
      }
      if (businessId != null) {
        body["businessId"] = businessId;
      }

      Execution result = await _functions.createExecution(
        functionId: "68c6e18b0017b2ae0b64",
        body: json.encode(body),
        method: ExecutionMethod.pOST,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Create order response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            return {
              'status': '200',
              'message': responseBody['message'] ?? 'Commande confirmée avec succès',
              'data': responseBody['data'],
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': '400',
              'message': responseBody['message'] ?? 'Erreur lors de la confirmation',
            };
          } else {
            return {
              'status': 'ERROR',
              'message': responseBody['message'] ?? 'Erreur inconnue',
            };
          }
        } else {
          return {
            'status': 'ERROR',
            'message': 'Réponse API invalide',
          };
        }
      } else {
        return {
          'status': 'ERROR',
          'message': 'Échec de l\'exécution de la fonction: ${result.status}',
        };
      }
    } catch (e) {
      print('Error creating order: $e');
      return {
        'status': 'ERROR',
        'message': 'Erreur de connexion: $e',
      };
    }
  }

  double calculateTotal(List<CartItem> items) {
    return items.fold(0, (sum, item) => sum + (item.price * item.quantity));
  }

  int calculateItemCount(List<CartItem> items) {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }
}