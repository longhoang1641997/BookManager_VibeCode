const Footer = () => {
  return (
    <footer className="bg-gray-800 text-gray-300 mt-auto">
      <div className="container mx-auto px-4 py-8">
        <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
          <div>
            <h3 className="text-white font-bold text-lg mb-4">Thư Viện Số</h3>
            <p className="text-sm">
              Hệ thống quản lý thư viện hiện đại, giúp bạn dễ dàng mượn và trả sách trực tuyến.
            </p>
          </div>
          <div>
            <h4 className="text-white font-semibold mb-4">Liên kết nhanh</h4>
            <ul className="space-y-2 text-sm">
              <li>
                <a href="/" className="hover:text-white transition-colors">
                  Trang chủ
                </a>
              </li>
              <li>
                <a href="/register" className="hover:text-white transition-colors">
                  Đăng ký
                </a>
              </li>
              <li>
                <a href="/login" className="hover:text-white transition-colors">
                  Đăng nhập
                </a>
              </li>
            </ul>
          </div>
          <div>
            <h4 className="text-white font-semibold mb-4">Liên hệ</h4>
            <p className="text-sm">
              Email: support@thuvienso.vn<br />
              Điện thoại: 0123 456 789
            </p>
          </div>
        </div>
        <div className="border-t border-gray-700 mt-8 pt-8 text-center text-sm">
          <p>&copy; 2024 Thư Viện Số. Tất cả quyền được bảo lưu.</p>
        </div>
      </div>
    </footer>
  );
};

export default Footer;

