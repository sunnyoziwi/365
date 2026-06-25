from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC
from bs4 import BeautifulSoup
import time
import json

def crawl_all():
    # 1. Đọc file danh sách tour
    with open("365care_tours_data.json", "r", encoding="utf-8") as f:
        tours = json.load(f)

    options = webdriver.ChromeOptions()
    options.add_argument('--disable-blink-features=AutomationControlled')
    # Nếu muốn chạy ẩn thì bỏ comment dòng dưới
    # options.add_argument('--headless') 
    
    driver = webdriver.Chrome(options=options)
    final_data = []

    try:
        for index, tour in enumerate(tours):
            print(f"\n[{index + 1}/{len(tours)}] Đang xử lý: {tour['title']}")
            driver.get(tour['link'])
            
            # Đợi Cloudflare và trang tải xong
            time.sleep(10)
            
            # 2. XỬ LÝ POPUP ĐẶT HÀNG (Nếu trang có nút này)
            try:
                popup_btn = WebDriverWait(driver, 5).until(
                    EC.element_to_be_clickable((By.CSS_SELECTOR, "button[data-target='#ekit-popup-modal']"))
                )
                driver.execute_script("arguments[0].click();", popup_btn)
                time.sleep(2)
            except:
                pass 

            # 3. XỬ LÝ TAB "TOUR PLAN" (Để hiện nội dung lịch trình)
            try:
                plan_tab = driver.find_element(By.XPATH, "//span[contains(text(), 'Tour Plan')]/..")
                driver.execute_script("arguments[0].click();", plan_tab)
                time.sleep(2)
            except:
                pass

            # 4. BÓC TÁCH DỮ LIỆU
            soup = BeautifulSoup(driver.page_source, "html.parser")
            
            # Giá tiền
            price_elem = soup.find("span", class_="booking__price")
            price = price_elem.text.strip() if price_elem else "Liên hệ"
            
            # Lịch trình (Accordion)
            itinerary = []
            for item in soup.find_all("div", class_="accordion-item"):
                header = item.find("div", class_="accordion-header")
                body = item.find("div", class_="accordion-body")
                if header and body:
                    itinerary.append({
                        "day": header.text.strip(),
                        "content": " ".join(body.text.split())
                    })
            
            # Bao gồm / Không bao gồm
            included = [li.text.strip() for li in soup.select(".type-included li")]
            excluded = [li.text.strip() for li in soup.select(".type-excluded li")]
            
            # Tổng hợp vào object
            tour_detail = tour.copy()
            tour_detail.update({
                "price": price,
                "itinerary": itinerary,
                "included": included,
                "excluded": excluded
            })
            
            final_data.append(tour_detail)
            print(f"   ✅ Đã xong tour này.")

        # 5. Lưu kết quả cuối cùng
        with open("365care_tours_FULL.json", "w", encoding="utf-8") as f:
            json.dump(final_data, f, ensure_ascii=False, indent=4)
            
        print("\n🎉 HOÀN TẤT! Dữ liệu nằm ở file '365care_tours_FULL.json'")

    except Exception as e:
        print(f"\n❌ Lỗi nghiêm trọng: {e}")
    finally:
        driver.quit()

if __name__ == "__main__":
    crawl_all()