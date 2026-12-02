**Configuration**

Once the JDownloader container has been graphically launched for the first time and you've logged in to your [My-JDownloader](https://my.jdownloader.org/login.html) account.

Find informations
```bash
sudo docker ps -a
```
output :
```bash
CONTAINER ID   IMAGE                   COMMAND   CREATED         STATUS         PORTS                                        NAMES
9faa323f6f5f   jlesage/jdownloader-2   "/init"   3 minutes ago   Up 3 minutes   3129/tcp, 5900/tcp, 0.0.0.0:5800->5800/tcp   jdownloader-2
```

Stop the container
```bash
sudo docker stop <ID>
```

Run the playbook again with the jd2 tag and the headless variables (see [defaults](defaults/main.yml)), to create the container once more:

```bash
ansible-playbook playbook.yml -i hosts --tags jd2 -K \
  -e containers_jd2_auto_remove=false -e containers_jd2_headless=1
```

You can also change these values directly in [defaults/main.yml](defaults/main.yml).

Now you can start and stop it, but your My-JDownloader account will always be present at each launch.

```bash
sudo docker start <ID>
sudo docker stop <ID>
```

The container may take some time to appear in My-JDownloader's interface.
