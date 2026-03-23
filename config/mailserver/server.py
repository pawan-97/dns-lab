"""
Mock SMTP Server for DNS Email Labs
Listens on port 25 and logs connection details
"""
import socket
import threading
import datetime
import sys

def handle_client(conn, addr):
    """Handle an SMTP client connection"""
    print(f"[{datetime.datetime.now()}] Connection from {addr}")
    conn.send(b"220 mail.lab.dns ESMTP DNS-Lab-Mail-Server Ready\r\n")
    
    try:
        while True:
            data = conn.recv(1024)
            if not data:
                break
            
            command = data.decode('utf-8', errors='ignore').strip()
            print(f"[{datetime.datetime.now()}] {addr}: {command}")
            
            if command.upper().startswith('EHLO') or command.upper().startswith('HELO'):
                conn.send(b"250-mail.lab.dns Hello\r\n")
                conn.send(b"250-SIZE 10240000\r\n")
                conn.send(b"250 OK\r\n")
            elif command.upper().startswith('MAIL FROM'):
                conn.send(b"250 OK - Sender accepted\r\n")
            elif command.upper().startswith('RCPT TO'):
                conn.send(b"250 OK - Recipient accepted\r\n")
            elif command.upper() == 'DATA':
                conn.send(b"354 Start mail input; end with <CRLF>.<CRLF>\r\n")
            elif command == '.':
                conn.send(b"250 OK - Message queued (not really, this is a lab!)\r\n")
            elif command.upper() == 'QUIT':
                conn.send(b"221 Bye\r\n")
                break
            else:
                conn.send(b"250 OK\r\n")
    except Exception as e:
        print(f"Error: {e}")
    finally:
        conn.close()

def main():
    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind(('0.0.0.0', 25))
    server.listen(5)
    print(f"[{datetime.datetime.now()}] Mock SMTP server listening on port 25")
    sys.stdout.flush()
    
    while True:
        conn, addr = server.accept()
        thread = threading.Thread(target=handle_client, args=(conn, addr))
        thread.daemon = True
        thread.start()

if __name__ == '__main__':
    main()
