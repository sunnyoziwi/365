import os
import time
import json
import requests
from bs4 import BeautifulSoup
from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC
from urllib.parse import urljoin, urlparse

# --- CẤU HÌNH ---
BASE_URL = "https://365caretravel.com"
TARGET_URL = f"{BASE_URL}/booking/"
OUTPUT_JSON = "all_tours_scraped.json"
IMG_DIR = os.path.join("assets", "tour_images")

# Danh sách từ khóa cấm (Để loại bỏ ảnh rác, cờ, icon...)
IMG_BLACKLIST = ["logo", "icon", "favicon", "avatar", "flag", "bg", "pattern", "button", "social"]

def get_wp_api_image(session, headers, slug):
    """Vẫn giữ hàm lấy ảnh gốc từ API (nếu có) để xếp lên đầu danh sách"""
    post_types = ["booking", "tour", "tours", "page", "post"]
    for pt in post_types:
        api_url = f"{BASE_URL}/wp-json/wp/v2/{pt}?slug={slug}&_embed=1"
        try:
            res = session.get(api_url, headers=headers, timeout=10)
            if res.status_code == 200:
                data = res.json()
                if data and isinstance(data, list) and len(data) > 0:
                    fm = data[0].get("_embedded", {}).get("wp:featuredmedia", [{}])
                    if fm and fm[0].get("source_url"):
                        return fm[0]["source_url"]
                    mid = data[0].get("featured_media", 0)
                    if mid:
                        mr = session.get(f"{BASE_URL}/wp-json/wp/v2/media/{mid}", headers=headers, timeout=8)
                        if mr.status_code == 200:
                            img_url = mr.json().get("source_url", "")
                            if img_url: return img_url
        except: continue
    return ""

def main():
    options = webdriver.ChromeOptions()
    options.add_argument('--disable-blink-features=AutomationControlled')
    # options.add_argument('--headless') 
    
    driver = webdriver.Chrome(options=options)
    os.makedirs(IMG_DIR, exist_ok=True)
    
    try:
        # ==============================================================
        # GIAI ĐOẠN 1: QUÉT LINK TOUR
        # ==============================================================
        print(f"🔍 Đang quét trang: {TARGET_URL} ...")
        driver.get(TARGET_URL)
        time.sleep(10) # Đợi Cloudflare
        
        soup_list = BeautifulSoup(driver.page_source, "html.parser")
        tour_links = []
        
        for a in soup_list.find_all("a", href=True):
            full_href = urljoin(TARGET_URL, a['href']).split('?')[0].split('#')[0]
            if full_href.startswith(TARGET_URL) and len(full_href) > len(TARGET_URL):
                if "/page/" not in full_href and full_href not in tour_links:
                    tour_links.append(full_href)
                    
        print(f"🎯 Đã tìm thấy {len(tour_links)} link tour.")
        if not tour_links: return

        # ==============================================================
        # GIAI ĐOẠN 2: BÓC DATA & TẢI TẤT CẢ ẢNH
        # ==============================================================
        final_data = []

        for index, link in enumerate(tour_links):
            print(f"\n[{index + 1}/{len(tour_links)}] {link}")
            
            parsed_path = urlparse(link).path
            slug = [p for p in parsed_path.split("/") if p][-1]
            
            driver.get(link)
            time.sleep(5) 
            
            try:
                popup_btn = WebDriverWait(driver, 3).until(
                    EC.element_to_be_clickable((By.CSS_SELECTOR, "button[data-target='#ekit-popup-modal']"))
                )
                driver.execute_script("arguments[0].click();", popup_btn)
                time.sleep(1)
            except: pass 

            try:
                plan_tab = driver.find_element(By.XPATH, "//span[contains(text(), 'Tour Plan')]/..")
                driver.execute_script("arguments[0].click();", plan_tab)
                time.sleep(1)
            except: pass

            session = requests.Session()
            for cookie in driver.get_cookies():
                session.cookies.set(cookie['name'], cookie['value'])
            headers = {"User-Agent": driver.execute_script("return navigator.userAgent;")}

            soup = BeautifulSoup(driver.page_source, "html.parser")

            # --- THU THẬP TẤT CẢ LINK ẢNH ---
            raw_image_urls = []
            
            # 1. Lấy ảnh gốc API nhét vào đầu danh sách (để làm ảnh bìa)
            api_img = get_wp_api_image(session, headers, slug)
            if api_img: raw_image_urls.append(api_img)
            
            # 2. Quét toàn bộ thẻ <img> trên HTML
            for img in soup.find_all("img"):
                src = img.get("data-src") or img.get("data-lazy-src") or img.get("src")
                if not src: continue
                
                # Loại bỏ đuôi query parameter (?v=123...)
                clean_src = src.split('?')[0]
                
                # Lọc kích thước (Nếu thẻ img có thuộc tính width < 100 thì bỏ qua luôn)
                try:
                    width = int(img.get("width", 999))
                    if width < 100: continue
                except: pass

                raw_image_urls.append(clean_src)

            # --- LỌC RÁC VÀ LOẠI BỎ TRÙNG LẶP ---
            final_image_urls = []
            for src in raw_image_urls:
                src_lower = src.lower()
                # Bỏ qua ảnh mã hóa, SVG, hoặc chứa từ khóa trong blacklist (flag, logo...)
                if src.startswith("data:") or src_lower.endswith(".svg"): continue
                if any(bad_word in src_lower for bad_word in IMG_BLACKLIST): continue
                
                # Tránh lấy ảnh trùng nhau
                if src not in final_image_urls:
                    final_image_urls.append(src)

            print(f"   🖼️ Tìm thấy {len(final_image_urls)} ảnh hợp lệ.")

            # --- TIẾN HÀNH TẢI HÀNG LOẠT ẢNH ---
            downloaded_paths = []
            for i, img_url in enumerate(final_image_urls):
                # Lấy đuôi file (jpg, png, webp...)
                ext = img_url.split('.')[-1]
                if ext.lower() not in ['jpg', 'jpeg', 'png', 'webp']: ext = 'jpg'
                
                filename = f"{slug}_{i+1}.{ext}"
                local_path = os.path.join(IMG_DIR, filename)
                
                try:
                    img_res = session.get(img_url, headers=headers, stream=True, timeout=10)
                    if img_res.status_code == 200:
                        with open(local_path, "wb") as f:
                            for chunk in img_res.iter_content(8192):
                                f.write(chunk)
                        downloaded_paths.append(local_path)
                        print(f"     💾 Đã tải: {filename}")
                except Exception:
                    pass # Bỏ qua nếu lỗi mạng 1 tấm ảnh

            # --- Lấy Text Data ---
            title_elem = soup.find(["h1", "h2"], class_=lambda c: c and "title" in c.lower())
            if not title_elem:
                title_elem = soup.find("h1")
            title = title_elem.text.strip() if title_elem else slug.replace("-", " ").title()

            price_elem = soup.find("span", class_="booking__price")
            price = price_elem.text.strip() if price_elem else "Liên hệ"
            
            itinerary = []
            for item in soup.find_all("div", class_="accordion-item"):
                header = item.find("div", class_="accordion-header")
                body = item.find("div", class_="accordion-body")
                if header and body:
                    itinerary.append({
                        "day": header.text.strip(),
                        "content": " ".join(body.text.split())
                    })
            
            included = [li.text.strip() for li in soup.select(".type-included li")]
            excluded = [li.text.strip() for li in soup.select(".type-excluded li")]
            
            # Cập nhật Object JSON
            tour_obj = {
                "title": title,
                "slug": slug,
                "link": link,
                "image_urls": final_image_urls,      # Toàn bộ link ảnh gốc
                "local_image_paths": downloaded_paths, # Toàn bộ đường dẫn ảnh đã tải trong máy
                "price": price,
                "itinerary": itinerary,
                "included": included,
                "excluded": excluded
            }
            final_data.append(tour_obj)
            
            with open(OUTPUT_JSON, "w", encoding="utf-8") as f:
                json.dump(final_data, f, ensure_ascii=False, indent=4)

        print(f"\n🎉 HOÀN TẤT! Đã cào thành công {len(final_data)} tour cùng toàn bộ thư viện ảnh.")

    except Exception as e:
        print(f"\n❌ Lỗi ngoài ý muốn: {e}")
    finally:
        driver.quit()

if __name__ == "__main__":
    main()