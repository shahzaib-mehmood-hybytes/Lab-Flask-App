# HYBYTES-LAB — Senior DevOps Troubleshooting Lab

## Objective

Your objective is to retrieve the final flag from the application.

---

## Access

You will receive:

- AWS Console Access
- SSH Private Key (`hybytes-lab-key.pem`)
- Bastion Public IP
- Private EC2 IP

---

## SSH Flow

### Connect to Bastion

```bash
ssh -i hybytes-lab-key.pem ubuntu@BASTION_PUBLIC_IP
```

---

### Connect to Private EC2

```bash
ssh ubuntu@PRIVATE_EC2_IP
```

---

## Application Location

Inside the private EC2:

```bash
cd /opt/hybytes-lab
```

---

## Success Criteria

The lab is considered complete when:

1. All infrastructure/networking issues are resolved
2. Docker services are functioning correctly
3. Containers are healthy and running
4. The application becomes accessible
5. Visiting the application returns:

```text
HYBYTES_LAB_FLAG=5520
```

---

## Final Expected Access

```text
http://PRIVATE_EC2_IP:5000
```

Good Luck 🙂
