import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../services/order_service.dart';
import 'dart:async';

class TrackingScreen extends StatefulWidget {
  final String orderId;
  final String userId;

  const TrackingScreen({
    Key? key,
    required this.orderId,
    required this.userId,
  }) : super(key: key);

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<double> _pulseAnimation;
  late Animation<Offset> _slideAnimation;

  final OrderService _orderService = OrderService();
  Order? _currentOrder;
  bool _isLoading = true;
  String? _errorMessage;
  Timer? _refreshTimer;

  // Mapping des statuts avec leurs étapes
  final Map<String, int> _statusStepMap = {
    'ordered': 0,
    'accepted': 1,
    'processing': 2,
    'ready': 3,
    'on_delivery': 4,
    'delivered_completed': 5,
    'rejected': -1,
    'cancelled': -1,
    'incident': -2,
  };

  List<TrackingStep> _steps = [];

  @override
  void initState() {
    super.initState();
    
    _initializeSteps();
    _initializeAnimations();
    _loadOrderDetails();
    
    // Rafraîchir automatiquement toutes les 30 secondes
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _loadOrderDetails(showLoading: false);
    });
  }

  void _initializeSteps() {
    _steps = [
      TrackingStep(
        title: 'Order Received',
        subtitle: 'Your order has been placed',
        icon: Icons.receipt_long,
        status: 'ordered',
      ),
      TrackingStep(
        title: 'Order Accepted',
        subtitle: 'Restaurant confirmed your order',
        icon: Icons.check_circle_outline,
        status: 'accepted',
      ),
      TrackingStep(
        title: 'Preparing',
        subtitle: 'Your food is being prepared',
        icon: Icons.restaurant_menu,
        status: 'processing',
      ),
      TrackingStep(
        title: 'Ready for Pickup',
        subtitle: 'Order is ready',
        icon: Icons.fastfood,
        status: 'ready',
      ),
      TrackingStep(
        title: 'On the Way',
        subtitle: 'Driver is delivering your order',
        icon: Icons.delivery_dining,
        status: 'on_delivery',
      ),
      TrackingStep(
        title: 'Delivered',
        subtitle: 'Order completed',
        icon: Icons.check_circle,
        status: 'delivered_completed',
      ),
    ];
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.3,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.elasticOut,
    ));

    _slideController.forward();
  }

  Future<void> _loadOrderDetails({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final result = await _orderService.fetchOrders(
        userId: widget.userId,
        orderId: widget.orderId,
      );

      if (result['status'] == '200') {
        final orders = result['data'] as List<Order>;
        if (orders.isNotEmpty) {
          setState(() {
            _currentOrder = orders.first;
            _isLoading = false;
            _errorMessage = null;
            _updateStepsWithTimestamps();
          });
        } else {
          setState(() {
            _errorMessage = 'Order not found'.tr();
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMessage = result['message'] ?? 'Failed to load order'.tr();
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Connection error'.tr();
        _isLoading = false;
      });
    }
  }

  void _updateStepsWithTimestamps() {
    if (_currentOrder == null) return;

    // Mise à jour des timestamps basés sur les vraies données
    final createdAt = _formatDateTime(_currentOrder!.createdAt);
    final updatedAt = _currentOrder!.updatedAt != null 
        ? _formatDateTime(_currentOrder!.updatedAt!) 
        : null;

    if (_steps.isNotEmpty) {
      _steps[0] = _steps[0].copyWith(subtitle: createdAt);
      
      // Si la commande a été mise à jour, utiliser ce timestamp
      if (updatedAt != null && _currentStatusStep > 0) {
        _steps[_currentStatusStep] = _steps[_currentStatusStep].copyWith(
          subtitle: updatedAt,
        );
      }
    }
  }

  String _formatDateTime(String dateTimeString) {
    try {
      final dateTime = DateTime.parse(dateTimeString);
      return DateFormat('hh:mm a, d MMM yyyy').format(dateTime);
    } catch (e) {
      return dateTimeString;
    }
  }

  int get _currentStatusStep {
    if (_currentOrder == null) return 0;
    return _statusStepMap[_currentOrder!.status] ?? 0;
  }

  bool get _isOrderCancelled {
    if (_currentOrder == null) return false;
    return _currentOrder!.status == 'cancelled' || 
           _currentOrder!.status == 'rejected';
  }

  bool get _hasIncident {
    if (_currentOrder == null) return false;
    return _currentOrder!.status == 'incident';
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _slideController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFFFF7F50)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: [
            Text(
              'Order Status'.tr(),
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'ORDER: ${widget.orderId.substring(0, 8).toUpperCase()}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFFFF7F50)),
            onPressed: () => _loadOrderDetails(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF7F50)))
          : _errorMessage != null
              ? _buildErrorState()
              : _buildMainContent(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            style: TextStyle(color: Colors.grey[600], fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => _loadOrderDetails(),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF7F50),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: Text('Retry'.tr()),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return SlideTransition(
      position: _slideAnimation,
      child: Column(
        children: [
          _buildOrderSummary(),
          if (_isOrderCancelled)
            _buildCancelledBanner()
          else if (_hasIncident)
            _buildIncidentBanner()
          else
            _buildFoodIllustration(),
          Expanded(
            child: _buildTrackingTimeline(),
          ),
          _buildActionButtons(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    if (_currentOrder == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order Total'.tr(),
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
              Text(
                '${_currentOrder!.totalAmount.toStringAsFixed(2)} DA',
                style: const TextStyle(
                  color: Color(0xFFFF7F50),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_currentOrder!.items.length} items',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCancelledBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.cancel, color: Colors.red[700], size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Cancelled'.tr(),
                  style: TextStyle(
                    color: Colors.red[900],
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _currentOrder!.status == 'rejected' 
                      ? 'The restaurant rejected this order'.tr()
                      : 'This order has been cancelled'.tr(),
                  style: TextStyle(
                    color: Colors.red[700],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncidentBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.warning, color: Colors.orange[700], size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Incident Reported'.tr(),
                  style: TextStyle(
                    color: Colors.orange[900],
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_currentOrder!.incidentReason != null)
                  Text(
                    _getIncidentReasonText(_currentOrder!.incidentReason!),
                    style: TextStyle(
                      color: Colors.orange[700],
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getIncidentReasonText(String reason) {
    switch (reason) {
      case 'lost':
        return 'Order was lost during delivery'.tr();
      case 'accident':
        return 'Accident occurred during delivery'.tr();
      case 'damaged':
        return 'Items were damaged'.tr();
      case 'payment_refused':
        return 'Payment was refused'.tr();
      default:
        return 'An incident occurred with your order'.tr();
    }
  }

  Widget _buildFoodIllustration() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 1000),
        tween: Tween(begin: 0.0, end: 1.0),
        builder: (context, value, child) {
          return Transform.scale(
            scale: value,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: const Color(0xFFFF7F50).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF7F50),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getStatusIcon(),
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _getStatusIcon() {
    if (_currentOrder == null) return Icons.restaurant;
    
    switch (_currentOrder!.status) {
      case 'ordered':
        return Icons.receipt_long;
      case 'accepted':
      case 'processing':
        return Icons.restaurant_menu;
      case 'ready':
        return Icons.fastfood;
      case 'on_delivery':
        return Icons.delivery_dining;
      case 'delivered_completed':
        return Icons.check_circle;
      default:
        return Icons.restaurant;
    }
  }

  Widget _buildTrackingTimeline() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: ListView.builder(
        itemCount: _isOrderCancelled || _hasIncident ? _currentStatusStep + 1 : _steps.length,
        itemBuilder: (context, index) {
          return _buildTimelineItem(index);
        },
      ),
    );
  }

  Widget _buildTimelineItem(int index) {
    final step = _steps[index];
    final currentStep = _currentStatusStep;
    final isCompleted = index < currentStep;
    final isCurrent = index == currentStep;
    final isLast = index == _steps.length - 1 || 
                   (_isOrderCancelled && index == currentStep) ||
                   (_hasIncident && index == currentStep);

    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 500 + (index * 200)),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    _buildStatusIcon(step, isCompleted, isCurrent),
                    if (!isLast) _buildConnectorLine(isCompleted),
                  ],
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: _buildStepContent(step, isCompleted, isCurrent, index),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusIcon(TrackingStep step, bool isCompleted, bool isCurrent) {
    if (isCurrent) {
      return AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _pulseAnimation.value,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _isOrderCancelled || _hasIncident 
                    ? Colors.red[400] 
                    : const Color(0xFFFF7F50),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_isOrderCancelled || _hasIncident 
                        ? Colors.red[400]! 
                        : const Color(0xFFFF7F50)).withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                _isOrderCancelled ? Icons.cancel : 
                _hasIncident ? Icons.warning : step.icon,
                color: Colors.white,
                size: 20,
              ),
            ),
          );
        },
      );
    }

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isCompleted 
                  ? const Color(0xFFFF7F50) 
                  : Colors.grey[300],
              shape: BoxShape.circle,
              border: isCompleted 
                  ? null 
                  : Border.all(color: Colors.grey[400]!, width: 2),
            ),
            child: Icon(
              isCompleted ? Icons.check : step.icon,
              color: isCompleted ? Colors.white : Colors.grey[600],
              size: 20,
            ),
          ),
        );
      },
    );
  }

  Widget _buildConnectorLine(bool isCompleted) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 800),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Container(
          width: 2,
          height: 60,
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                isCompleted 
                    ? const Color(0xFFFF7F50) 
                    : Colors.grey[300]!,
                isCompleted 
                    ? const Color(0xFFFF7F50).withOpacity(0.3) 
                    : Colors.grey[200]!,
              ],
              stops: [0.0, value],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepContent(TrackingStep step, bool isCompleted, bool isCurrent, int index) {
    return Container(
      padding: const EdgeInsets.only(bottom: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            step.title.tr(),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isCompleted || isCurrent ? Colors.black87 : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.access_time,
                size: 14,
                color: Colors.grey[500],
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  step.subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_currentOrder == null) return const SizedBox.shrink();

    final status = _currentOrder!.status;
    final canCancel = _orderService.canCancelOrder(status);
    final isDelivered = status == 'delivered_completed';
    final isActive = !_isOrderCancelled && !_hasIncident && !isDelivered;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        children: [
          if (isDelivered)
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 1200),
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, 50 * (1 - value)),
                  child: Opacity(
                    opacity: value,
                    child: ElevatedButton(
                      onPressed: () => _showDeliveryConfirmation(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF7F50),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                        elevation: 4,
                      ),
                      child: Text(
                        'Confirm Delivery'.tr(),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          if (canCancel && isActive)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton(
                onPressed: () => _showCancelDialog(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red[600],
                  side: BorderSide(color: Colors.red[300]!),
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: Text('Cancel Order'.tr()),
              ),
            ),
        ],
      ),
    );
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Cancel Order?'.tr()),
        content: Text('Are you sure you want to cancel this order?'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('No'.tr()),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _cancelOrder();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[600],
              foregroundColor: Colors.white,
            ),
            child: Text('Yes, Cancel'.tr()),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelOrder() async {
    setState(() => _isLoading = true);

    try {
      final result = await _orderService.cancelOrder(
        userId: widget.userId,
        orderId: widget.orderId,
      );

      if (result['status'] == '200') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Order cancelled successfully'.tr()),
              backgroundColor: Colors.green,
            ),
          );
          _loadOrderDetails();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed to cancel order'.tr()),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Connection error'.tr()),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  void _showDeliveryConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFFF7F50),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text('Delivery Confirmed!'.tr())),
          ],
        ),
        content: Text('Thank you for confirming your delivery. Enjoy your meal!'.tr()),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text(
              'OK'.tr(),
              style: const TextStyle(color: Color(0xFFFF7F50)),
            ),
          ),
        ],
      ),
    );
  }
}

class TrackingStep {
  final String title;
  final String subtitle;
  final IconData icon;
  final String status;

  TrackingStep({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.status,
  });

  TrackingStep copyWith({
    String? title,
    String? subtitle,
    IconData? icon,
    String? status,
  }) {
    return TrackingStep(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      icon: icon ?? this.icon,
      status: status ?? this.status,
    );
  }
}