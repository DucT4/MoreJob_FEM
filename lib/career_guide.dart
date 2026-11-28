import 'package:flutter/material.dart';

import 'theme.dart';

class CareerGuide {
  final String id;
  final String name;
  final String shortName;
  final String description;
  final IconData icon;
  final String searchKeyword;
  final String interviewPosition;
  final List<String> skills;
  final List<String> roles;
  final List<String> related;

  const CareerGuide({
    required this.id,
    required this.name,
    required this.shortName,
    required this.description,
    required this.icon,
    required this.searchKeyword,
    required this.interviewPosition,
    required this.skills,
    required this.roles,
    required this.related,
  });
}

const List<CareerGuide> careerGuides = [
  CareerGuide(
    id: 'shoe-design',
    name: 'Thiết kế giày',
    shortName: 'Giày & phụ kiện',
    description:
        'Phát triển ý tưởng, phom dáng, vật liệu và bản vẽ kỹ thuật cho sản phẩm giày.',
    icon: Icons.shopping_bag_outlined,
    searchKeyword: 'thiết kế giày',
    interviewPosition: 'Thực tập sinh thiết kế giày',
    skills: ['Phác thảo', 'Vật liệu', 'Bản vẽ kỹ thuật', 'Tạo mẫu'],
    roles: [
      'Footwear Designer',
      'Product Developer',
      'Kỹ thuật mẫu',
      'Thiết kế phụ kiện'
    ],
    related: ['Thiết kế thời trang', 'Phát triển sản phẩm', 'Merchandising'],
  ),
  CareerGuide(
    id: 'fashion-design',
    name: 'Thiết kế thời trang',
    shortName: 'Thời trang',
    description:
        'Nghiên cứu xu hướng, xây dựng bộ sưu tập và phối hợp để đưa thiết kế vào sản xuất.',
    icon: Icons.checkroom_outlined,
    searchKeyword: 'thiết kế thời trang',
    interviewPosition: 'Thực tập sinh thiết kế thời trang',
    skills: ['Minh họa thời trang', 'Rập & may', 'Màu sắc', 'Nghiên cứu xu hướng'],
    roles: ['Fashion Designer', 'Stylist', 'Thiết kế rập', 'Merchandiser'],
    related: ['Thiết kế giày', 'Visual Merchandising', 'Sản xuất may mặc'],
  ),
  CareerGuide(
    id: 'graphic-design',
    name: 'Thiết kế đồ họa',
    shortName: 'Thiết kế sáng tạo',
    description:
        'Biến thông điệp thành hệ thống hình ảnh cho thương hiệu, sản phẩm và truyền thông số.',
    icon: Icons.palette_outlined,
    searchKeyword: 'thiết kế đồ họa',
    interviewPosition: 'Thực tập sinh thiết kế đồ họa',
    skills: ['Bố cục', 'Typography', 'Công cụ thiết kế', 'Tư duy thương hiệu'],
    roles: [
      'Graphic Designer',
      'Brand Designer',
      'UI Designer',
      'Content Designer'
    ],
    related: ['UI/UX', 'Marketing', 'Sản xuất nội dung'],
  ),
  CareerGuide(
    id: 'technology',
    name: 'Công nghệ thông tin',
    shortName: 'Công nghệ',
    description:
        'Xây dựng, kiểm thử và vận hành sản phẩm phần mềm giải quyết nhu cầu người dùng.',
    icon: Icons.code_rounded,
    searchKeyword: 'công nghệ thông tin',
    interviewPosition: 'Thực tập sinh phát triển phần mềm',
    skills: ['Lập trình', 'Cơ sở dữ liệu', 'Git', 'Giải quyết vấn đề'],
    roles: [
      'Frontend Developer',
      'Backend Developer',
      'QA/QC',
      'Data Analyst'
    ],
    related: ['Sản phẩm số', 'Phân tích dữ liệu', 'An toàn thông tin'],
  ),
  CareerGuide(
    id: 'marketing',
    name: 'Marketing & Truyền thông',
    shortName: 'Marketing',
    description:
        'Nghiên cứu khách hàng, xây dựng nội dung và triển khai chiến dịch trên nhiều kênh.',
    icon: Icons.campaign_outlined,
    searchKeyword: 'marketing',
    interviewPosition: 'Thực tập sinh Marketing',
    skills: ['Nội dung', 'Phân tích dữ liệu', 'Social Media', 'Lập kế hoạch'],
    roles: [
      'Content Marketing',
      'Digital Marketing',
      'Account',
      'PR Executive'
    ],
    related: ['Kinh doanh', 'Thiết kế đồ họa', 'Thương mại điện tử'],
  ),
  CareerGuide(
    id: 'business',
    name: 'Kinh doanh & Bán hàng',
    shortName: 'Kinh doanh',
    description:
        'Tìm kiếm cơ hội, tư vấn giải pháp và phát triển quan hệ bền vững với khách hàng.',
    icon: Icons.business_center_outlined,
    searchKeyword: 'kinh doanh',
    interviewPosition: 'Thực tập sinh kinh doanh',
    skills: ['Giao tiếp', 'Tư vấn', 'Đàm phán', 'Quản lý khách hàng'],
    roles: [
      'Sales Executive',
      'Business Development',
      'Account Executive',
      'Telesales'
    ],
    related: ['Marketing', 'Chăm sóc khách hàng', 'Thương mại điện tử'],
  ),
  CareerGuide(
    id: 'finance',
    name: 'Tài chính & Kế toán',
    shortName: 'Tài chính',
    description:
        'Theo dõi số liệu, kiểm soát chứng từ và hỗ trợ quyết định tài chính của tổ chức.',
    icon: Icons.monetization_on_outlined,
    searchKeyword: 'tài chính kế toán',
    interviewPosition: 'Thực tập sinh tài chính kế toán',
    skills: ['Excel', 'Nghiệp vụ kế toán', 'Phân tích số liệu', 'Tính chính xác'],
    roles: [
      'Kế toán viên',
      'Finance Intern',
      'Kiểm toán',
      'Phân tích tài chính'
    ],
    related: ['Ngân hàng', 'Thuế', 'Vận hành doanh nghiệp'],
  ),
  CareerGuide(
    id: 'human-resources',
    name: 'Nhân sự & Hành chính',
    shortName: 'Nhân sự',
    description:
        'Thu hút, hỗ trợ và phát triển con người trong suốt hành trình tại doanh nghiệp.',
    icon: Icons.people_outline_rounded,
    searchKeyword: 'nhân sự hành chính',
    interviewPosition: 'Thực tập sinh nhân sự',
    skills: ['Giao tiếp', 'Tuyển dụng', 'Tổ chức', 'Tin học văn phòng'],
    roles: [
      'HR Intern',
      'Talent Acquisition',
      'C&B',
      'Hành chính nhân sự'
    ],
    related: ['Đào tạo', 'Vận hành', 'Truyền thông nội bộ'],
  ),
];

class CareerGuideSection extends StatefulWidget {
  final void Function(String position) onInterview;
  final void Function(String keyword) onSearchJobs;

  const CareerGuideSection({
    super.key,
    required this.onInterview,
    required this.onSearchJobs,
  });

  @override
  State<CareerGuideSection> createState() => _CareerGuideSectionState();
}

class _CareerGuideSectionState extends State<CareerGuideSection> {
  String _selectedId = careerGuides.first.id;

  @override
  Widget build(BuildContext context) {
    final career = careerGuides.firstWhere(
      (c) => c.id == _selectedId,
      orElse: () => careerGuides.first,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: MoreJobColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0F3560),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MoreJobColors.brandSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 18,
                  color: MoreJobColors.brand,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CẨM NANG NGHỀ NGHIỆP',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: MoreJobColors.brand,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Khám phá ngành phù hợp với bạn',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: MoreJobColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Xem công việc tiêu biểu, kỹ năng nên chuẩn bị và những hướng nghề liên quan trước khi bắt đầu ứng tuyển.',
            style: TextStyle(fontSize: 13, color: MoreJobColors.muted, height: 1.45),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.show_chart_rounded, size: 14, color: MoreJobColors.brand),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Mức lương được xem từ từng tin tuyển dụng thực tế, không dùng con số ước đoán.',
                    style: TextStyle(fontSize: 11, color: MoreJobColors.muted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Horizontal tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: careerGuides.map((guide) {
                final isSelected = guide.id == career.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(
                      guide.icon,
                      size: 16,
                      color: isSelected ? Colors.white : MoreJobColors.brand,
                    ),
                    label: Text(guide.name),
                    selected: isSelected,
                    selectedColor: MoreJobColors.navy,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : MoreJobColors.ink,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12.5,
                    ),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: isSelected ? MoreJobColors.navy : const Color(0xFFE2E8F0),
                    ),
                    onSelected: (_) => setState(() => _selectedId = guide.id),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          // Active career card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF7ED), Colors.white],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFEDD5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFFEDD5)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0CFF7A11),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(career.icon, size: 28, color: MoreJobColors.brand),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'KHÁM PHÁ NGHỀ NGHIỆP',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: MoreJobColors.brand,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            career.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: MoreJobColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            career.description,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: MoreJobColors.muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Action buttons: Tìm việc ngành này & Luyện phỏng vấn
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MoreJobColors.brand,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => widget.onSearchJobs(career.searchKeyword),
                        icon: const Icon(Icons.search, size: 16),
                        label: const Text(
                          'Tìm việc',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: MoreJobColors.navy,
                          side: const BorderSide(color: MoreJobColors.navy),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => widget.onInterview(career.interviewPosition),
                        icon: const Icon(Icons.mic_none_rounded, size: 16),
                        label: const Text(
                          'Luyện phỏng vấn',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildChipSection('Kỹ năng nên chuẩn bị', career.skills, MoreJobColors.navy),
                const SizedBox(height: 12),
                _buildChipSection('Cơ hội việc làm', career.roles, MoreJobColors.brand),
                const SizedBox(height: 12),
                _buildChipSection('Ngành liên quan có thể thử', career.related, const Color(0xFF475569)),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () => widget.onSearchJobs(career.searchKeyword),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(child: Text(
                        'Xem tin và mức lương thực tế',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: MoreJobColors.brand,
                        ),
                      )),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, size: 14, color: MoreJobColors.brand),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChipSection(String title, List<String> items, Color accentColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: MoreJobColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: items.map((item) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                item,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: MoreJobColors.ink,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
