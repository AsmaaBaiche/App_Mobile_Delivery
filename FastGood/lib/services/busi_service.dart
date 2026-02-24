import 'dart:async';
import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/config.dart';
import '../data/models/business_model.dart';
import '../data/models/category_model.dart';

class BusinessServicee {
   FlutterSecureStorage storage = FlutterSecureStorage();

  // Fetch business data using manageBusiness function
  Future<Map<String, dynamic>> fetchBusiness({String? businessId, bool fetchAll = false}) async {
    Client client = Client()
        .setEndpoint(Config.appwriteEndpoint)
        .setProject(Config.appwriteProjectId)
        .setSelfSigned(status: true);
    Functions functions = Functions(client);

    try {
      Map<String, dynamic> requestBody = {
        "fetch_all": fetchAll,
      };

      // Add business_id only if provided
      if (businessId != null && businessId.isNotEmpty) {
        requestBody["business_id"] = businessId;
      }

      Execution result = await functions.createExecution(
        functionId: "68b06a1c001734b1deaa",
        body: json.encode(requestBody),
        method: ExecutionMethod.gET,
      );

      if (result.status == 'completed') {
        final responseBody = json.decode(result.responseBody);
        print('Business fetch response: $responseBody');

        if (responseBody['status'] == 200) {
          return {
            'status': '200',
            'data': responseBody['data'] ?? [],
          };
        } else if (responseBody['status'] == 400) {
          return {
            'status': '400',
            'message': 'Missing required parameters',
          };
        } else {
          return {
            'status': 'ERR',
            'message': 'Unknown error occurred',
          };
        }
      } else {
        print('Function execution failed: ${result.status}');
        return {
          'status': 'ERR',
          'message': 'Function execution failed',
        };
      }
    } catch (e) {
      print('Error fetching business: $e');
      return {
        'status': 'ERR',
        'message': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> fetchCategories(
  // String? id,
  // String? businessId,
  // String? categoryId,
  bool fetchAll ,
    Account account,
       Databases databases
) async {
  Client client = Client()
      .setEndpoint(Config.appwriteEndpoint)
      .setProject(Config.appwriteProjectId)
      .setSelfSigned(status: true);
  Functions functions = Functions(client);

  try {
    Execution result = await functions.createExecution(
      functionId: "68b07eb9000825b2ef4e",
      body: json.encode({
          "fetch_all": true,
        }),
      method: ExecutionMethod.gET,
    );

    if (result.status == 'completed') {
      final responseBody = json.decode(result.responseBody);
      print('Categories fetch response: $responseBody');

      if (responseBody['status'] == '200') {
        return {
          'status': '200',
          'data': responseBody['data'] ?? [],
        };
      } else if (responseBody['status'] == '400') {
        return {
          'status': '400',
          'message': 'Missing required parameters',
        };
      } else {
        return {
          'status': 'ERR',
          'message': 'Unknown error occurred',
        };
      }
    } else {
      print('Function execution failed: ${result.status}');
      return {
        'status': 'ERR',
        'message': 'Function execution failed',
      };
    }
  } catch (e) {
    print('Error fetching categories: $e');
    return {
      'status': 'ERR',
      'message': e.toString(),
    };
  }
}

Future<Map<String, dynamic>> fetchSubCategories(
  String businessCategoryId,
  Account account,
  Databases databases,
) async {
  Client client = Client()
      .setEndpoint(Config.appwriteEndpoint)
      .setProject(Config.appwriteProjectId)
      .setSelfSigned(status: true);
  Functions functions = Functions(client);

  try {
    Execution result = await functions.createExecution(
      functionId: "68b07cb9000ee15b4150", // ID correct
      body: json.encode({
        "business_category_id": businessCategoryId,
      }),
      method: ExecutionMethod.gET,
    );

    if (result.status == 'completed') {
      final responseBody = json.decode(result.responseBody);
      print('SubCategories fetch response: $responseBody');

      final status = responseBody['status'].toString();
      if (status == '200') {
        return {
          'status': '200',
          'data': responseBody['data'] ?? [],
        };
      } else if (status == '400') {
        return {
          'status': '400',
          'message': 'Missing required parameters',
        };
      } else {
        return {
          'status': 'ERR',
          'message': 'Unknown error',
        };
      }
    } else {
      return {
        'status': 'ERR',
        'message': 'Function execution failed',
      };
    }
  } catch (e) {
    print('Error fetching subcategories: $e');
    return {
      'status': 'ERR',
      'message': e.toString(),
    };
  }
}

Future<Map<String, dynamic>> fetchProducts(
  bool fetchAll,
  Account account,
  Databases databases,
) async {
  Client client = Client()
      .setEndpoint(Config.appwriteEndpoint)
      .setProject(Config.appwriteProjectId)
      .setSelfSigned(status: true);
  Functions functions = Functions(client);

  try {
    Execution result = await functions.createExecution(
      functionId: "68b45cc60024e653e0ed",
      body: json.encode({
        "fetch_all": true,
      }),
      method: ExecutionMethod.gET,
    );

    if (result.status == 'completed') {
      final responseBody = json.decode(result.responseBody);
      print('Products fetch response: $responseBody');

      final status = responseBody['status'].toString();
      if (status == '200') {
        return {
          'status': '200',
          'data': responseBody['data'] ?? [],
        };
      } else if (status == '400') {
        return {
          'status': '400',
          'message': 'Missing required parameters',
        };
      } else {
        return {
          'status': 'ERR',
          'message': 'Unknown error',
        };
      }
    } else {
      return {
        'status': 'ERR',
        'message': 'Function execution failed',
      };
    }
  } catch (e) {
    print('Error fetching products: $e');
    return {
      'status': 'ERR',
      'message': e.toString(),
    };
  }
}

Future<Map<String, dynamic>> fetchProductsByBusinessCategory(
  String businessCategoryId,
  Account account,
  Databases databases,
) async {
  Client client = Client()
      .setEndpoint(Config.appwriteEndpoint)
      .setProject(Config.appwriteProjectId)
      .setSelfSigned(status: true);
  Functions functions = Functions(client);

  try {
    Execution result = await functions.createExecution(
      functionId: "manageProducts",
      body: json.encode({
        "business_category_id": businessCategoryId,
      }),
      method: ExecutionMethod.gET,
    );

    if (result.status == 'completed') {
      final responseBody = json.decode(result.responseBody);
      if (responseBody['status'].toString() == '200') {
        return {'status': '200', 'data': responseBody['data'] ?? []};
      } else {
        return {'status': 'ERR', 'message': responseBody['message']};
      }
    } else {
      return {'status': 'ERR', 'message': 'Execution failed'};
    }
  } catch (e) {
    return {'status': 'ERR', 'message': e.toString()};
  }
}
Future<Map<String, dynamic>> fetchProductsBySubCategory(
  String productCategoryId,
  Account account,
  Databases databases,
) async {
  Client client = Client()
      .setEndpoint(Config.appwriteEndpoint)
      .setProject(Config.appwriteProjectId)
      .setSelfSigned(status: true);
  Functions functions = Functions(client);

  try {
    Execution result = await functions.createExecution(
      functionId: "manageProducts",
      body: json.encode({
        "product_category_id": productCategoryId,
      }),
      method: ExecutionMethod.gET,
    );

    if (result.status == 'completed') {
      final responseBody = json.decode(result.responseBody);
      if (responseBody['status'].toString() == '200') {
        return {'status': '200', 'data': responseBody['data'] ?? []};
      } else {
        return {'status': 'ERR', 'message': responseBody['message']};
      }
    } else {
      return {'status': 'ERR', 'message': 'Execution failed'};
    }
  } catch (e) {
    return {'status': 'ERR', 'message': e.toString()};
  }
}

}
