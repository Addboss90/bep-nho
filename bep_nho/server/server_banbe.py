"""Máy chủ riêng cho BẢN BẠN BÈ (acc3 22/12/2026). Dùng lại toàn bộ luật của server.py đặt cùng thư mục,
chỉ khác cổng (8302), chứng chỉ, dữ liệu (thư mục riêng) và chịu được kết nối treo:
bắt tay TLS làm trong luồng của từng khách, quá 60 giây im lặng thì ngắt, nên 1 máy treo không chặn cả quán."""
import ssl
import sys
from http.server import ThreadingHTTPServer

import server as goc

PORT = 8302


class Handler(goc.Handler):
    timeout = 60


class Server(ThreadingHTTPServer):
    daemon_threads = True

    def handle_error(self, request, client_address):
        print("loi ket noi:", type(sys.exc_info()[1]).__name__)


if __name__ == "__main__":
    goc.initialize_database()
    httpd = Server((goc.HOST, PORT), Handler)
    tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls.minimum_version = ssl.TLSVersion.TLSv1_2
    tls.load_cert_chain(goc.CERT_PATH, goc.KEY_PATH)
    httpd.socket = tls.wrap_socket(httpd.socket, server_side=True, do_handshake_on_connect=False)
    httpd.serve_forever()
