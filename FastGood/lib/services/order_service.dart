import 'dart:async';
import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart';
import '../config/config.dart';

// Enums pour les statuts et codes d'incident
enum OrderStatus {
  ordered,
  accepted,
  rejected,
  cancelled,
  processing,
  ready,
  onDelivery,
  deliveredCompleted,
  incident;

  String get value {
    switch (this) {
      case OrderStatus.ordered:
        return 'ordered';
      case OrderStatus.accepted:
        return 'accepted';
      case OrderStatus.rejected:
        return 'rejected';
      case OrderStatus.cancelled:
        return 'cancelled';
      case OrderStatus.processing:
        return 'processing';
      case OrderStatus.ready:
        return 'ready';
      case OrderStatus.onDelivery:
        return 'on_delivery';
      case OrderStatus.deliveredCompleted:
        return 'delivered_completed';
      case OrderStatus.incident:
        return 'incident';
    }
  }

  static OrderStatus fromString(String status) {
    switch (status) {
      case 'ordered':
        return OrderStatus.ordered;
      case 'accepted':
        return OrderStatus.accepted;
      case 'rejected':
        return OrderStatus.rejected;
      case 'cancelled':
        return OrderStatus.cancelled;
      case 'processing':
        return OrderStatus.processing;
      case 'ready':
        return OrderStatus.ready;
      case 'on_delivery':
        return OrderStatus.onDelivery;
      case 'delivered_completed':
        return OrderStatus.deliveredCompleted;
      case 'incident':
        return OrderStatus.incident;
      default:
        return OrderStatus.ordered;
    }
  }
}

enum IncidentReason {
  lost,
  accident,
  damaged,
  paymentRefused;

  String get value {
    switch (this) {
      case IncidentReason.lost:
        return 'lost';
      case IncidentReason.accident:
        return 'accident';
      case IncidentReason.damaged:
        return 'damaged';
      case IncidentReason.paymentRefused:
        return 'payment_refused';
    }
  }
}

// Modèles de données
class OrderItem {
  final String? id;
  final String productId;
  final String name;
  final double price;
  final int quantity;
  final String? imageUrl;
  final String? status;
  final String? incidentReason;
  final Map<String, dynamic>? product;

  OrderItem({
    this.id,
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    this.imageUrl,
    this.status,
    this.incidentReason,
    this.product,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['\$id'] ?? json['id'],
      productId: json['productId'] ?? '',
      name: json['name'] ?? 'Produit inconnu',
      price: (json['price'] ?? 0).toDouble(),
      quantity: json['quantity'] ?? 0,
      imageUrl: json['imageUrl'] ?? json['imageURL'],
      status: json['status'],
      incidentReason: json['incidentReason'],
      product: json['product'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'productId': productId,
      'name': name,
      'price': price,
      'quantity': quantity,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (status != null) 'status': status,
      if (incidentReason != null) 'incidentReason': incidentReason,
      if (product != null) 'product': product,
    };
  }
}

class Order {
  final String id;
  final String userId;
  final String businessId;
  final String? parentOrderId;
  final String status;
  final String shippingAddress;
  final String? customerNotes;
  final double totalAmount;
  final List<OrderItem> items;
  final String createdAt;
  final String? updatedAt;
  final String? incidentReason;

  Order({
    required this.id,
    required this.userId,
    required this.businessId,
    this.parentOrderId,
    required this.status,
    required this.shippingAddress,
    this.customerNotes,
    required this.totalAmount,
    required this.items,
    required this.createdAt,
    this.updatedAt,
    this.incidentReason,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    List<OrderItem> orderItems = [];
    if (json['items'] != null) {
      orderItems = (json['items'] as List)
          .map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    return Order(
      id: json['\$id'] ?? json['id'] ?? '',
      userId: json['userId'] ?? '',
      businessId: json['businessId'] ?? '',
      parentOrderId: json['parentOrderId'],
      status: json['status'] ?? 'ordered',
      shippingAddress: json['shippingAddress'] ?? '',
      customerNotes: json['customerNotes'],
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      items: orderItems,
      createdAt: json['createdAt'] ?? json['\$createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? json['\$updatedAt'],
      incidentReason: json['incidentReason'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'businessId': businessId,
      if (parentOrderId != null) 'parentOrderId': parentOrderId,
      'status': status,
      'shippingAddress': shippingAddress,
      if (customerNotes != null) 'customerNotes': customerNotes,
      'totalAmount': totalAmount,
      'items': items.map((item) => item.toJson()).toList(),
      'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (incidentReason != null) 'incidentReason': incidentReason,
    };
  }
}

class CheckoutResponse {
  final String? parentOrderId;
  final List<Order> orders;
  final double totalAmount;
  final int totalItems;

  CheckoutResponse({
    this.parentOrderId,
    required this.orders,
    required this.totalAmount,
    required this.totalItems,
  });

  factory CheckoutResponse.fromJson(Map<String, dynamic> json) {
    List<Order> ordersList = [];
    if (json['orders'] != null) {
      ordersList = (json['orders'] as List)
          .map((order) => Order.fromJson(order as Map<String, dynamic>))
          .toList();
    }

    return CheckoutResponse(
      parentOrderId: json['parentOrderId'],
      orders: ordersList,
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      totalItems: json['totalItems'] ?? 0,
    );
  }
}

// Service de gestion des commandes
class OrderService {
  static final OrderService _instance = OrderService._internal();
  factory OrderService() => _instance;

  OrderService._internal() {
    _functions = Functions(_client);
  }

  final Client _client = Client()
      .setEndpoint(Config.appwriteEndpoint)
      .setProject(Config.appwriteProjectId)
      .setSelfSigned(status: true);

  late Functions _functions;

  static const String _functionId = "68c6e18b0017b2ae0b64";

  // Helper method pour vérifier le succès
  bool _isSuccessStatus(dynamic status) {
    if (status is int) {
      return status == 200;
    } else if (status is String) {
      return status == '200' || status == 'success';
    }
    return false;
  }

  // Helper method pour vérifier les erreurs client
  bool _isClientErrorStatus(dynamic status) {
    if (status is int) {
      return status >= 400 && status < 500;
    } else if (status is String) {
      final intStatus = int.tryParse(status);
      return intStatus != null && intStatus >= 400 && intStatus < 500;
    }
    return false;
  }

  /// Crée une commande à partir du panier (Checkout)
  /// Convertit le panier en une ou plusieurs commandes groupées par business
  Future<Map<String, dynamic>> createOrder({
    required String userId,
    required String shippingAddress,
    String customerNotes = "",
  }) async {
    try {
      final Execution result = await _functions.createExecution(
        functionId: _functionId,
        body: json.encode({
          "userId": userId,
          "shippingAddress": shippingAddress,
          "customerNotes": customerNotes,
        }),
        method: ExecutionMethod.pOST,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Create order response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            final data = responseBody['data'];
            CheckoutResponse? checkoutResponse;

            if (data != null) {
              try {
                checkoutResponse = CheckoutResponse.fromJson(data);
              } catch (e) {
                print('Error parsing checkout response: $e');
              }
            }

            return {
              'status': '200',
              'message':
                  responseBody['message'] ?? 'Commande créée avec succès',
              'data': checkoutResponse,
              'rawData': data,
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': responseBody['status'].toString(),
              'message': responseBody['message'] ??
                  'Erreur lors de la création de la commande',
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

  /// Récupère les commandes d'un utilisateur ou d'un business
  Future<Map<String, dynamic>> fetchOrders({
    String? userId,
    String? businessId,
    String? orderId,
    String? status,
    String? parentOrderId,
    int limit = 50,
    String? callerType,
  }) async {
    try {
      if (userId == null && businessId == null) {
        return {
          'status': '400',
          'message': 'userId ou businessId est requis',
        };
      }

      final Map<String, dynamic> params = {};
      if (userId != null) params['userId'] = userId;
      if (businessId != null) params['businessId'] = businessId;
      if (orderId != null) params['orderId'] = orderId;
      if (status != null) params['status'] = status;
      if (parentOrderId != null) params['parentOrderId'] = parentOrderId;
      params['limit'] = limit;
      if (callerType != null) params['callerType'] = callerType;

      final Execution result = await _functions.createExecution(
        functionId: _functionId,
        body: json.encode(params),
        method: ExecutionMethod.gET,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Fetch orders response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            final data = responseBody['data'];
            List<Order> orders = [];

            if (data != null && data['orders'] != null) {
              try {
                orders = (data['orders'] as List)
                    .map((order) =>
                        Order.fromJson(order as Map<String, dynamic>))
                    .toList();
              } catch (e) {
                print('Error parsing orders: $e');
              }
            }

            return {
              'status': '200',
              'message':
                  responseBody['message'] ?? 'Commandes récupérées avec succès',
              'data': orders,
              'rawData': data,
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': responseBody['status'].toString(),
              'message':
                  responseBody['message'] ?? 'Erreur lors de la récupération',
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
      print('Error fetching orders: $e');
      return {
        'status': 'ERROR',
        'message': 'Erreur de connexion: $e',
      };
    }
  }

  /// Met à jour le statut d'une commande ou d'un item de commande
  Future<Map<String, dynamic>> updateOrderStatus({
    required String userId,
    String? orderId,
    String? orderItemId,
    String? status,
    String? incidentReason,
    String? shippingAddress,
    String? customerNotes,
    String updateType = "order",
  }) async {
    try {
      final Map<String, dynamic> params = {
        "updateType": updateType,
        "userId": userId,
      };

      if (updateType == "order") {
        if (orderId == null) {
          return {
            'status': '400',
            'message': 'orderId est requis pour la mise à jour de commande',
          };
        }
        params['orderId'] = orderId;
        if (status != null) params['status'] = status;
        if (incidentReason != null) params['incidentReason'] = incidentReason;
        if (shippingAddress != null)
          params['shippingAddress'] = shippingAddress;
        if (customerNotes != null) params['customerNotes'] = customerNotes;
      } else if (updateType == "orderItem") {
        if (orderItemId == null || status == null) {
          return {
            'status': '400',
            'message':
                'orderItemId et status sont requis pour la mise à jour d\'item',
          };
        }
        params['orderItemId'] = orderItemId;
        params['status'] = status;
        if (incidentReason != null) params['incidentReason'] = incidentReason;
      }

      final Execution result = await _functions.createExecution(
        functionId: _functionId,
        body: json.encode(params),
        method: ExecutionMethod.pUT,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Update order status response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            final data = responseBody['data'];
            Order? updatedOrder;

            if (data != null && data['order'] != null) {
              try {
                updatedOrder =
                    Order.fromJson(data['order'] as Map<String, dynamic>);
              } catch (e) {
                print('Error parsing updated order: $e');
              }
            }

            return {
              'status': '200',
              'message': responseBody['message'] ?? 'Mise à jour réussie',
              'data': updatedOrder,
              'rawData': data,
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': responseBody['status'].toString(),
              'message':
                  responseBody['message'] ?? 'Erreur lors de la mise à jour',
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
      print('Error updating order status: $e');
      return {
        'status': 'ERROR',
        'message': 'Erreur de connexion: $e',
      };
    }
  }

  /// Annule une commande
  Future<Map<String, dynamic>> cancelOrder({
    required String userId,
    required String orderId,
  }) async {
    try {
      final Execution result = await _functions.createExecution(
        functionId: _functionId,
        body: json.encode({
          "userId": userId,
          "orderId": orderId,
        }),
        method: ExecutionMethod.dELETE,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Cancel order response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            final data = responseBody['data'];
            Order? cancelledOrder;

            if (data != null && data['order'] != null) {
              try {
                cancelledOrder =
                    Order.fromJson(data['order'] as Map<String, dynamic>);
              } catch (e) {
                print('Error parsing cancelled order: $e');
              }
            }

            return {
              'status': '200',
              'message':
                  responseBody['message'] ?? 'Commande annulée avec succès',
              'data': cancelledOrder,
              'rawData': data,
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': responseBody['status'].toString(),
              'message':
                  responseBody['message'] ?? 'Erreur lors de l\'annulation',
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
      print('Error cancelling order: $e');
      return {
        'status': 'ERROR',
        'message': 'Erreur de connexion: $e',
      };
    }
  }

  /// Vérifie si une commande peut être annulée
  bool canCancelOrder(String status) {
    return status == 'ordered' || status == 'accepted';
  }

  /// Vérifie si une transition de statut est valide
  bool isValidStatusTransition(String currentStatus, String newStatus) {
    final validTransitions = {
      'ordered': ['accepted', 'rejected', 'cancelled'],
      'accepted': ['processing', 'cancelled'],
      'processing': ['ready'],
      'ready': ['on_delivery'],
      'on_delivery': ['delivered_completed', 'incident'],
    };

    return validTransitions[currentStatus]?.contains(newStatus) ?? false;
  }

  /// Calcule le total d'une commande
  double calculateOrderTotal(List<OrderItem> items) {
    return items.fold(0.0, (sum, item) => sum + (item.price * item.quantity));
  }

  /// Compte le nombre total d'items dans une commande
  int calculateTotalItems(List<OrderItem> items) {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }

  Future<Map<String, dynamic>> fetchUserOrders({
    String? userId,
  }) async {
    try {
      if (userId == null) {
        return {
          'status': '400',
          'message': 'userId  est requis',
        };
      }

      final Execution result = await _functions.createExecution(
        functionId: _functionId,
        body: json.encode(
          {
            "userId": userId,
          },
        ),
        method: ExecutionMethod.gET,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Fetch orders response: $responseBody');

        if (responseBody != null && responseBody.containsKey('status')) {
          if (_isSuccessStatus(responseBody['status'])) {
            final data = responseBody['data'];
            List<Order> orders = [];

            if (data != null && data['orders'] != null) {
              try {
                orders = (data['orders'] as List)
                    .map((order) =>
                        Order.fromJson(order as Map<String, dynamic>))
                    .toList();
              } catch (e) {
                print('Error parsing orders: $e');
              }
            }

            return {
              'status': '200',
              'message':
                  responseBody['message'] ?? 'Commandes récupérées avec succès',
              'data': orders,
              'rawData': data,
            };
          } else if (_isClientErrorStatus(responseBody['status'])) {
            return {
              'status': responseBody['status'].toString(),
              'message':
                  responseBody['message'] ?? 'Erreur lors de la récupération',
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
      print('Error fetching orders: $e');
      return {
        'status': 'ERROR',
        'message': 'Erreur de connexion: $e',
      };
    }
  }
}
