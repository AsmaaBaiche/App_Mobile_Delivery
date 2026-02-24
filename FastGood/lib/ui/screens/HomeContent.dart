import 'package:appwrite/appwrite.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import '../widgets/permission_card.dart';
import '../../services/auth_service.dart';
import '../../config/config.dart';
import '../screens/authentication_screen.dart';
import '../../services/user_service.dart';
import '../../services/busi_service.dart';
import '../screens/product_detail_screen.dart';
import '../../data/models/product.dart';

class Category {
  final String id;
  final String name;

  Category({required this.id, required this.name});

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['category_id'] ?? json['\$id'] ?? '',
      name: json['name'] ?? '',
    );
  }
}

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  _HomeContentState createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent>
    with TickerProviderStateMixin {
  bool _showNotificationPermission = true;
  FlutterSecureStorage storage = FlutterSecureStorage();
  final account = Config.getAccount();
  final databases = Config.getDatabases();
  late AuthService _authService;
  late AnimationController _animationController;
  late AnimationController _categoriesAnimationController;
  late AnimationController _productsAnimationController;
  late AnimationController _slideAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<Offset> _slideFromBottomAnimation;
  
  bool _isLoading = true;
  bool fetchAll = true;
  final BusinessServicee _businessService = BusinessServicee();
  List<Category> categoriesList = [];
  List<Product> productsList = [];
  String? selectedCategoryId;
  String? selectedBusinessCategoryId;
  String? selectedSubCategoryId;
  String userName = "";
  String userSurname = "";
  List<Category> subCategories = [];

  final businessServicee = BusinessServicee();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _loadUserInfo();
    _checkNotificationPermissionStatus();
    _saveSession();
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _categoriesAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _productsAnimationController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    
    _slideAnimationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _slideAnimation = Tween<double>(
      begin: -50.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));
    
    _slideFromBottomAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideAnimationController,
      curve: Curves.easeOutCubic,
    ));
    
    _fetchCategories();
    _fetchProducts();
    
    _animationController.forward();
    _slideAnimationController.forward();
  }

  Future<void> _loadUserInfo() async {
    final userService = UserService();
    final user = await userService.getUserProfile();
    if (user != null) {
      setState(() {
        userName = user['user_name'] ?? "";
        userSurname = user['family_name'] ?? "";
      });
    }
  }

  Future<void> _fetchCategories() async {
    print('Starting fetchCategories...');
    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _businessService.fetchCategories(
        true,
        account,
        databases,
      );

      if (result['status'] == '200' && result['data'] != null) {
        final List<dynamic> categoriesData = result['data'] as List<dynamic>;
        final List<Category> loadedCategories =
            categoriesData.map<Category>((cat) {
          return Category.fromJson(cat);
        }).toList();

        setState(() {
          categoriesList = loadedCategories;
        });
        
        _categoriesAnimationController.forward();
        
        // After categories are loaded, fetch all subcategories
        _fetchAllSubCategories();
      } else {
        print('Error fetching categories: ${result['message']}');
      }
    } catch (e) {
      print('Error fetching categories: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchProducts() async {
    setState(() => _isLoading = true);

    try {
      final result =
          await _businessService.fetchProducts(true, account, databases);
      if (result['status'] == '200') {
        final List<Product> productNames = (result['data'] as List)
            .map<Product>((p) => Product.fromJson(p))
            .toList();
        setState(() {
          productsList = productNames;
          selectedBusinessCategoryId = null;
          selectedSubCategoryId = null;
        });
        
        _productsAnimationController.forward();
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchProductsByCategory(String categoryId) async {
    setState(() => _isLoading = true);

    try {
      final result = await _businessService.fetchProductsByBusinessCategory(
          categoryId, account, databases);
      if (result['status'] == '200') {
        final List<Product> productNames = (result['data'] as List)
            .map<Product>((p) => Product.fromJson(p))
            .toList();
        setState(() {
          productsList = productNames;
          selectedBusinessCategoryId = categoryId;
          selectedSubCategoryId = null;
        });
        
        _productsAnimationController.reset();
        _productsAnimationController.forward();
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchProductsBySubCategory(String subCategoryId) async {
    setState(() => _isLoading = true);

    try {
      final result = await _businessService.fetchProductsBySubCategory(
          subCategoryId, account, databases);
      if (result['status'] == '200') {
        final List<Product> productNames = (result['data'] as List)
            .map<Product>((p) => Product.fromJson(p))
            .toList();
        setState(() {
          productsList = productNames;
          selectedSubCategoryId = subCategoryId;
        });
        
        _productsAnimationController.reset();
        _productsAnimationController.forward();
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchSubCategories(String categoryId) async {
    print('Fetching subcategories for $categoryId');
    setState(() {
      _isLoading = true;
      selectedCategoryId = categoryId;
    });

    try {
      final result = await _businessService.fetchSubCategories(
        categoryId,
        account,
        databases,
      );

      if (result['status'] == '200' && result['data'] != null) {
        final List<dynamic> subCatData = result['data'];
        final List<Category> loadedSubCats = subCatData.map<Category>((sub) {
          return Category.fromJson(sub);
        }).toList();

        setState(() {
          subCategories = loadedSubCats;
        });
      } else {
        print('Error fetching subcategories: ${result['message']}');
      }
    } catch (e) {
      print('Exception fetching subcategories: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Fetch ALL subcategories at initialization to display them always
  Future<void> _fetchAllSubCategories() async {
    print('Fetching all subcategories...');
    
    try {
      List<Category> allSubCats = [];
      
      // Fetch subcategories for each category
      for (var category in categoriesList) {
        final result = await _businessService.fetchSubCategories(
          category.id,
          account,
          databases,
        );

        if (result['status'] == '200' && result['data'] != null) {
          final List<dynamic> subCatData = result['data'];
          final List<Category> loadedSubCats = subCatData.map<Category>((sub) {
            return Category.fromJson(sub);
          }).toList();
          
          allSubCats.addAll(loadedSubCats);
        }
      }

      setState(() {
        subCategories = allSubCats;
      });
    } catch (e) {
      print('Exception fetching all subcategories: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _categoriesAnimationController.dispose();
    _productsAnimationController.dispose();
    _slideAnimationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkNotificationPermissionStatus() async {
    final prefs = await SharedPreferences.getInstance();
    bool alreadyRequested =
        prefs.getBool('notification_permission_requested') ?? false;
    if (mounted) {
      setState(() {
        _showNotificationPermission = !alreadyRequested;
      });
    }
  }

  Future<void> _saveSession() async {
    final sessionID = await storage.read(key: 'session_id');
    if (sessionID == null) {
      final id = await storage.read(key: 'new_user_id');
      final phoneNumber = await storage.read(key: 'phoneNumber');
      if (id != null && phoneNumber != null) {
        _authService.uploadUserSession(phoneNumber, id, account, databases);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildEnhancedHeader(),
                Expanded(
                  child: SlideTransition(
                    position: _slideFromBottomAnimation,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),
                          _buildAnimatedCategoriesSection(),
                          if (subCategories.isNotEmpty) ...[
                            const SizedBox(height: 26),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Row(
                                children: [
                                  Container(
                                    width: 5,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFFFF8C42), Color(0xFFFFA96F)],
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                      ),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    "Subcategories".tr(),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF2D3748),
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const Spacer(),
                                  // Container(
                                  //   padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  //   decoration: BoxDecoration(
                                  //     color: const Color(0xFFFF8C42).withOpacity(0.12),
                                  //     borderRadius: BorderRadius.circular(12),
                                  //   ),
                                  //   child: Text(
                                  //     '${subCategories.length}',
                                  //     style: const TextStyle(
                                  //       fontSize: 13,
                                  //       fontWeight: FontWeight.w700,
                                  //       color: Color(0xFFFF8C42),
                                  //     ),
                                  //   ),
                                  // ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 48,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                physics: const BouncingScrollPhysics(),
                                itemCount: subCategories.length,
                                itemBuilder: (context, index) {
                                  final subCategory = subCategories[index];
                                  final isSelected = subCategory.id == selectedSubCategoryId;
                                  
                                  return TweenAnimationBuilder<double>(
                                    duration: Duration(milliseconds: 200 + (index * 80)),
                                    tween: Tween(begin: 0.0, end: 1.0),
                                    builder: (context, value, child) {
                                      return Transform.scale(
                                        scale: value,
                                        child: GestureDetector(
                                          onTap: () {
                                            _fetchProductsBySubCategory(subCategory.id);
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 300),
                                            margin: const EdgeInsets.only(right: 12),
                                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                                            decoration: BoxDecoration(
                                              color: isSelected ? const Color(0xFFFF8C42) : Colors.white,
                                              borderRadius: BorderRadius.circular(24),
                                              border: Border.all(
                                                color: isSelected 
                                                    ? const Color(0xFFFF8C42)
                                                    : const Color(0xFFFF8C42).withOpacity(0.35),
                                                width: 2,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: isSelected 
                                                      ? const Color(0xFFFF8C42).withOpacity(0.35)
                                                      : Colors.grey.withOpacity(0.08),
                                                  spreadRadius: 0,
                                                  blurRadius: isSelected ? 10 : 6,
                                                  offset: Offset(0, isSelected ? 3 : 2),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (isSelected)
                                                  Container(
                                                    padding: const EdgeInsets.all(3),
                                                    margin: const EdgeInsets.only(right: 7),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white.withOpacity(0.3),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(
                                                      Icons.check_rounded,
                                                      size: 12,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                Text(
                                                  subCategory.name,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: isSelected ? Colors.white : const Color(0xFF1F2937),
                                                    letterSpacing: 0.2,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                          _buildAnimatedProductsSection(),
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_showNotificationPermission) _buildPermissionCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedHeader() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFFF6B35),
                const Color(0xFFFF8C42),
                const Color(0xFFFFA96F),
              ],
            ),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF6B35).withOpacity(0.25),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Column(
            children: [
              Transform.translate(
                offset: Offset(0, _slideAnimation.value),
                child: Opacity(
                  opacity: _fadeAnimation.value,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.3),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.restaurant_menu_rounded,
                                      color: Colors.white,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Bonjour'.tr(),
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(0.85),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          userName.isNotEmpty ? '$userName $userSurname' : 'Guest',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.3,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.notifications_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                spreadRadius: 0,
                                blurRadius: 30,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFFF6B35), Color(0xFFFF8C42)],
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: const Icon(
                                  Icons.search_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  decoration: InputDecoration(
                                    hintText: "Search your favorite food...".tr(),
                                    border: InputBorder.none,
                                    hintStyle: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1F2937),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8F9FA),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Icon(
                                  Icons.tune_rounded,
                                  color: Color(0xFFFF6B35),
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnimatedCategoriesSection() {
    return AnimatedBuilder(
      animation: _categoriesAnimationController,
      builder: (context, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 18, left: 20, right: 20),
              child: Row(
                children: [
                  Container(
                    width: 5,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF6B35), Color(0xFFFF8C42)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Categories".tr(),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2D3748),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const Spacer(),
                  // Container(
                  //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  //   decoration: BoxDecoration(
                  //     color: const Color(0xFFFF6B35).withOpacity(0.1),
                  //     borderRadius: BorderRadius.circular(12),
                  //   ),
                  //   child: Text(
                  //     '${categoriesList.length}',
                  //     style: const TextStyle(
                  //       fontSize: 14,
                  //       fontWeight: FontWeight.w700,
                  //       color: Color(0xFFFF6B35),
                  //     ),
                  //   ),
                  // ),
                ],
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                physics: const BouncingScrollPhysics(),
                itemCount: categoriesList.length,
                itemBuilder: (context, index) {
                  final cat = categoriesList[index];
                  final isSelected = cat.id == selectedCategoryId;
                  
                  return TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: 300 + (index * 100)),
                    tween: Tween(begin: 0.0, end: 1.0),
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: value,
                        child: GestureDetector(
                          onTap: () {
                            _fetchProductsByCategory(cat.id);
                            // Don't clear subcategories, just mark this category as selected
                            setState(() {
                              selectedCategoryId = cat.id;
                              selectedSubCategoryId = null; // Clear subcategory selection
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            margin: const EdgeInsets.only(right: 12),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFFF6B35) : Colors.white,
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: isSelected 
                                    ? const Color(0xFFFF6B35) 
                                    : const Color(0xFFFF6B35).withOpacity(0.3),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isSelected
                                      ? const Color(0xFFFF6B35).withOpacity(0.4)
                                      : Colors.grey.withOpacity(0.08),
                                  spreadRadius: 0,
                                  blurRadius: isSelected ? 12 : 8,
                                  offset: Offset(0, isSelected ? 4 : 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isSelected)
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.25),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                Text(
                                  cat.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected ? Colors.white : const Color(0xFF1F2937),
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAnimatedProductsSection() {
    return AnimatedBuilder(
      animation: _productsAnimationController,
      builder: (context, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, top: 28, bottom: 18),
              child: Row(
                children: [
                  Container(
                    width: 5,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF6B35), Color(0xFFFF8C42)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Produits".tr(),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2D3748),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF6B35).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.restaurant_menu_rounded,
                          size: 16,
                          color: Color(0xFFFF6B35),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${productsList.length}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFF6B35),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: productsList.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.75,
                ),
                itemBuilder: (context, index) {
                  final product = productsList[index];
                  final formatter = NumberFormat('#,##0.00', 'en_US');
                  final priceText = '${formatter.format(product.price)} da';

                  return TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: 300 + (index * 60)),
                    tween: Tween(begin: 0.0, end: 1.0),
                    builder: (context, value, child) {
                      // alternate vertical offset for a staggered look
                      final double offsetY = index % 2 == 0 ? 10.0 : -6.0;
                      return Transform.translate(
                        offset: Offset(0, offsetY),
                        child: Transform.scale(
                          scale: value,
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ProductDetailScreen(product: product),
                                ),
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFF6B35).withOpacity(0.08),
                                    blurRadius: 15,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Image with favorite button
                                  Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(20),
                                          topRight: Radius.circular(20),
                                        ),
                                        child: Container(
                                          height: 135,
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.grey[100]!,
                                                Colors.grey[50]!,
                                              ],
                                            ),
                                          ),
                                          child: (product.imageUrl != null && product.imageUrl!.isNotEmpty)
                                              ? Image.network(
                                                  product.imageUrl!,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (context, error, stackTrace) => _buildPlaceholderImage(),
                                                )
                                              : _buildPlaceholderImage(),
                                        ),
                                      ),
                                   
                                    ],
                                  ),
                                  // Product details
                                  Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Product name
                                        Text(
                                          product.name,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF1F2937),
                                            letterSpacing: 0.3,
                                            height: 1.3,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        // Product description
                                        if (product.description.isNotEmpty)
                                          Text(
                                            product.description,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.grey[600],
                                              height: 1.4,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        const SizedBox(height: 10),
                                        // Price and delivery badge
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 10, 
                                                  vertical: 8
                                                ),
                                                decoration: BoxDecoration(
                                                  gradient: const LinearGradient(
                                                    colors: [Color(0xFFFF6B35), Color(0xFFFF8C42)],
                                                  ),
                                                  borderRadius: BorderRadius.circular(14),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: const Color(0xFFFF6B35).withOpacity(0.35),
                                                      blurRadius: 8,
                                                      offset: const Offset(0, 4),
                                                    ),
                                                  ],
                                                ),
                                                child: Text(
                                                  priceText,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 13,
                                                    letterSpacing: 0.3,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                              ),
                                            ),
                                            if (product.isDeliverable) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: Colors.green.withOpacity(0.15),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: const Icon(
                                                  Icons.delivery_dining_rounded,
                                                  size: 18,
                                                  color: Colors.green,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPermissionCard() {
    // Custom modern permission modal
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.4),
        alignment: Alignment.center,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF6B35).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active,
                  color: Color(0xFFFF6B35),
                  size: 36,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Autorisation_de_notifications'.tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Recevez_des_notifications_sur_vos_commandes_et_offres_spéciales'
                    .tr(),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFBDBDBD)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        _handleNotificationDenied();
                      },
                      child: Text('Refuser'.tr()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6B35),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _handleNotificationPermission,
                      child: Text('Autoriser'.tr()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleNotificationPermission() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      bool alreadyRequested =
          prefs.getBool('notification_permission_requested') ?? false;

      if (alreadyRequested) {
        await ph.Permission.notification.isGranted;
        if (mounted) {
          setState(() {
            _showNotificationPermission = false;
          });
        }
        return;
      }

      ph.PermissionStatus status = await ph.Permission.notification.request();
      await Future.delayed(const Duration(milliseconds: 500));

      await prefs.setBool('notification_permission_requested', true);

      if (mounted) {
        setState(() {
          _showNotificationPermission = false;
        });
      }

      if (!status.isGranted) {
        _handleNotificationDenied();
      }
    } catch (e) {
      print('Erreur lors de la demande de permission de notification: $e');
      if (mounted) {
        setState(() {
          _showNotificationPermission = false;
        });
      }
    }
  }

  void _handleNotificationDenied() {
    if (mounted) {
      setState(() {
        _showNotificationPermission = false;
      });
    }
  }

  Widget _buildPlaceholderImage() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.image_outlined,
        color: Colors.white,
        size: 32,
      ),
    );
  }
}