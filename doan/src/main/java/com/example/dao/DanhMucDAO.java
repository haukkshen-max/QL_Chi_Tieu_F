package com.example.dao;

import com.example.model.DanhMuc;
import com.example.util.DatabaseConnection;

import java.sql.*;
import java.text.Normalizer;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class DanhMucDAO {

    
    //Kiểm tra tên danh mục đã tồn tại 

    public boolean tonTaiTenDanhMuc(String tenDanhMuc, String loai, String scopeUserSoTaiKhoan) {
        String ten = tenDanhMuc != null ? tenDanhMuc.trim() : "";
        String loaiCheck = (loai == null || loai.isBlank()) ? "chi" : loai.trim().toLowerCase();

        if (ten.isEmpty()) return false;

        String sql;
        if (scopeUserSoTaiKhoan == null) {
            sql = "SELECT 1 FROM danh_muc " +
                  "WHERE loai = ? AND so_tai_khoan IS NULL " +
                  "AND LOWER(TRIM(ten_danh_muc)) = LOWER(TRIM(?)) LIMIT 1";
        } else {
            sql = "SELECT 1 FROM danh_muc " +
                  "WHERE loai = ? AND (so_tai_khoan IS NULL OR so_tai_khoan = ?) " +
                  "AND LOWER(TRIM(ten_danh_muc)) = LOWER(TRIM(?)) LIMIT 1";
        }

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, loaiCheck);
            if (scopeUserSoTaiKhoan == null) {
                pstmt.setString(2, ten);
            } else {
                pstmt.setString(2, scopeUserSoTaiKhoan);
                pstmt.setString(3, ten);
            }
            ResultSet rs = pstmt.executeQuery();
            return rs.next();
        } catch (SQLException e) {
            e.printStackTrace();
            return false;
        }
    }

    
    // Kiểm tra trùng tên CHỈ trong danh mục con 
    public boolean tonTaiTenDanhMucCon(String tenDanhMuc, String loai, String scopeUserSoTaiKhoan, Integer excludeId) {
        String ten = tenDanhMuc != null ? tenDanhMuc.trim() : "";
        String loaiCheck = (loai == null || loai.isBlank()) ? "chi" : loai.trim().toLowerCase();
        if (ten.isEmpty()) return false;

        // So sánh mềm: không phân biệt hoa/thường, có dấu/không dấu, khoảng trắng/ký tự đặc biệt.
        String tenChuan = normalizeCategoryName(ten);
        List<DanhMuc> dsTheoLoai = layDanhMucTheoLoai(scopeUserSoTaiKhoan, loaiCheck);
        for (DanhMuc dm : dsTheoLoai) {
            if (dm.getParentId() == null) continue; // Chỉ xét danh mục con
            if (excludeId != null && dm.getId() == excludeId) continue;

            String tenHienCo = dm.getTenDanhMuc() != null ? dm.getTenDanhMuc() : "";
            if (tenChuan.equals(normalizeCategoryName(tenHienCo))) {
                return true;
            }
        }
        return false;
    }

    private String normalizeCategoryName(String input) {
        if (input == null) return "";
        String s = input.trim().toLowerCase(Locale.ROOT)
                .replace('đ', 'd')
                .replace('Đ', 'd');
        s = Normalizer.normalize(s, Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "");
        return s.replaceAll("[^a-z0-9]", "");
    }
    
    // Lấy tất cả danh mục 
    public List<DanhMuc> layTatCaDanhMuc(String soTaiKhoan) {
        List<DanhMuc> danhSachDanhMuc = new ArrayList<>();
        String sql = "SELECT dm.*, parent.ten_danh_muc AS ten_danh_muc_cha " +
                    "FROM danh_muc dm " +
                    "LEFT JOIN danh_muc parent ON dm.parent_id = parent.id " +
                    "WHERE dm.so_tai_khoan IS NULL OR dm.so_tai_khoan = ? " +
                    "ORDER BY dm.so_tai_khoan IS NULL DESC, COALESCE(dm.parent_id, dm.id), dm.parent_id IS NULL DESC, dm.ten_danh_muc";
        
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setString(1, soTaiKhoan);
            ResultSet rs = pstmt.executeQuery();
            
            while (rs.next()) {
                DanhMuc dm = new DanhMuc(
                    rs.getInt("id"),
                    rs.getString("ten_danh_muc"),
                    rs.getString("mo_ta"),
                    rs.getString("loai") != null ? rs.getString("loai") : "chi",
                    rs.getString("so_tai_khoan"),
                    (Integer) rs.getObject("parent_id"),
                    rs.getString("ten_danh_muc_cha")
                );
                danhSachDanhMuc.add(dm);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return danhSachDanhMuc;
    }

    // Lấy danh mục theo loại  cho một user 
    public List<DanhMuc> layDanhMucTheoLoai(String soTaiKhoan, String loai) {
        List<DanhMuc> result = new ArrayList<>();
        String sql = "SELECT dm.*, parent.ten_danh_muc AS ten_danh_muc_cha " +
                    "FROM danh_muc dm " +
                    "LEFT JOIN danh_muc parent ON dm.parent_id = parent.id " +
                    "WHERE dm.loai = ? AND (dm.so_tai_khoan IS NULL OR dm.so_tai_khoan = ?) " +
                    "ORDER BY COALESCE(dm.parent_id, dm.id), dm.parent_id IS NULL DESC, dm.ten_danh_muc";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, loai);
            pstmt.setString(2, soTaiKhoan);
            ResultSet rs = pstmt.executeQuery();
            while (rs.next()) {
                result.add(new DanhMuc(
                    rs.getInt("id"),
                    rs.getString("ten_danh_muc"),
                    rs.getString("mo_ta"),
                    loai,
                    rs.getString("so_tai_khoan"),
                    (Integer) rs.getObject("parent_id"),
                    rs.getString("ten_danh_muc_cha")));
            }
        } catch (SQLException e) { e.printStackTrace(); }
        return result;
    }

    // Lấy CHỈ danh mục con theo loại 
    public List<DanhMuc> layDanhMucConTheoLoai(String soTaiKhoan, String loai) {
        List<DanhMuc> result = new ArrayList<>();
        String sql = "SELECT dm.*, parent.ten_danh_muc AS ten_danh_muc_cha " +
                    "FROM danh_muc dm " +
                    "LEFT JOIN danh_muc parent ON dm.parent_id = parent.id " +
                    "WHERE dm.loai = ? AND dm.parent_id IS NOT NULL " +
                    "AND (dm.so_tai_khoan IS NULL OR dm.so_tai_khoan = ?) " +
                    "ORDER BY parent.ten_danh_muc, dm.ten_danh_muc";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, loai);
            pstmt.setString(2, soTaiKhoan);
            ResultSet rs = pstmt.executeQuery();
            while (rs.next()) {
                result.add(new DanhMuc(
                    rs.getInt("id"),
                    rs.getString("ten_danh_muc"),
                    rs.getString("mo_ta"),
                    loai,
                    rs.getString("so_tai_khoan"),
                    (Integer) rs.getObject("parent_id"),
                    rs.getString("ten_danh_muc_cha")));
            }
        } catch (SQLException e) { e.printStackTrace(); }
        return result;
    }

    // Lấy ID của danh mục "Thu khác" mặc định 
    public Integer layIdThuKhacMacDinh() {
        String sql = "SELECT id FROM danh_muc WHERE ten_danh_muc = 'Thu khác' AND loai = 'thu' AND so_tai_khoan IS NULL LIMIT 1";
        try (Connection conn = DatabaseConnection.getConnection();
             Statement stmt = conn.createStatement();
             ResultSet rs = stmt.executeQuery(sql)) {
            if (rs.next()) return rs.getInt("id");
        } catch (SQLException e) { e.printStackTrace(); }
        return null;
    }
    
    // Lấy tất cả danh mục 
    public List<DanhMuc> layTatCaDanhMuc() {
        List<DanhMuc> danhSachDanhMuc = new ArrayList<>();
        String sql = "SELECT dm.*, parent.ten_danh_muc AS ten_danh_muc_cha " +
                    "FROM danh_muc dm " +
                    "LEFT JOIN danh_muc parent ON dm.parent_id = parent.id " +
                    "WHERE dm.so_tai_khoan IS NULL " +
                    "ORDER BY COALESCE(dm.parent_id, dm.id), dm.parent_id IS NULL DESC, dm.ten_danh_muc";
        
        try (Connection conn = DatabaseConnection.getConnection();
             Statement stmt = conn.createStatement();
             ResultSet rs = stmt.executeQuery(sql)) {
            
            while (rs.next()) {
                DanhMuc dm = new DanhMuc(
                    rs.getInt("id"),
                    rs.getString("ten_danh_muc"),
                    rs.getString("mo_ta"),
                    rs.getString("loai") != null ? rs.getString("loai") : "chi",
                    rs.getString("so_tai_khoan"),
                    (Integer) rs.getObject("parent_id"),
                    rs.getString("ten_danh_muc_cha")
                );
                danhSachDanhMuc.add(dm);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return danhSachDanhMuc;
    }
    
    // Lấy danh mục theo ID
    public DanhMuc layDanhMucTheoId(int id) {
        String sql = "SELECT dm.*, parent.ten_danh_muc AS ten_danh_muc_cha " +
                    "FROM danh_muc dm " +
                    "LEFT JOIN danh_muc parent ON dm.parent_id = parent.id " +
                    "WHERE dm.id = ?";
        
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, id);
            ResultSet rs = pstmt.executeQuery();
            
            if (rs.next()) {
                return new DanhMuc(
                    rs.getInt("id"),
                    rs.getString("ten_danh_muc"),
                    rs.getString("mo_ta"),
                    rs.getString("loai") != null ? rs.getString("loai") : "chi",
                    rs.getString("so_tai_khoan"),
                    (Integer) rs.getObject("parent_id"),
                    rs.getString("ten_danh_muc_cha")
                );
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        
        return null;
    }
    
    // Thêm danh mục mới 
    public boolean themDanhMuc(DanhMuc danhMuc) {
        // Chặn cứng ở DAO: danh mục con cùng loại không được trùng tên dù khác cha.
        if (danhMuc.getParentId() != null &&
                tonTaiTenDanhMucCon(danhMuc.getTenDanhMuc(), danhMuc.getLoai(), danhMuc.getSoTaiKhoan(), null)) {
            return false;
        }

        String sql = "INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id) VALUES (?, ?, ?, ?, ?)";
        
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setString(1, danhMuc.getTenDanhMuc());
            pstmt.setString(2, danhMuc.getMoTa());
            pstmt.setString(3, danhMuc.getLoai() != null ? danhMuc.getLoai() : "chi");
            pstmt.setString(4, danhMuc.getSoTaiKhoan());
            if (danhMuc.getParentId() != null) pstmt.setInt(5, danhMuc.getParentId());
            else pstmt.setNull(5, Types.INTEGER);
            
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
            return false;
        }
    }
    
    // Sửa danh mục
    public boolean suaDanhMuc(DanhMuc danhMuc) {
        // Chặn cứng ở DAO: danh mục con cùng loại không được trùng tên dù khác cha.
        if (danhMuc.getParentId() != null &&
                tonTaiTenDanhMucCon(danhMuc.getTenDanhMuc(), danhMuc.getLoai(), danhMuc.getSoTaiKhoan(), danhMuc.getId())) {
            return false;
        }

        String sql = "UPDATE danh_muc SET ten_danh_muc = ?, mo_ta = ?, parent_id = ? WHERE id = ?";
        
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setString(1, danhMuc.getTenDanhMuc());
            pstmt.setString(2, danhMuc.getMoTa());
            if (danhMuc.getParentId() != null) pstmt.setInt(3, danhMuc.getParentId());
            else pstmt.setNull(3, Types.INTEGER);
            pstmt.setInt(4, danhMuc.getId());
            
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
            return false;
        }
    }
    
    // Xóa danh mục
    public boolean xoaDanhMuc(int id) {
        String sql = "DELETE FROM danh_muc WHERE id = ?";
        
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, id);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
            return false;
        }
    }
    
}
