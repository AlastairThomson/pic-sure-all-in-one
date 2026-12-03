FROM jenkins/jenkins:2.536-jdk21

COPY plugins.yml /usr/share/jenkins/ref/plugins.yml
COPY config.xml /var/jenkins_home/config.xml
COPY scriptApproval.xml /var/jenkins_home/scriptApproval.xml
COPY hudson.tasks.Maven.xml /var/jenkins_home/hudson.tasks.Maven.xml

USER root 

RUN echo deb http://archive.debian.org/debian stretch-backports main >> /etc/apt/sources.list

RUN apt-get update
RUN apt-get -y install apt-utils
RUN apt-get -y install maven
RUN apt-get -y install jq

RUN curl -fsSL https://get.docker.com | sh
RUN docker --version

RUN apt-get -y install uuid-runtime

# Fetch plugin metadata and binaries from archives.jenkins.io, which serves
# them directly. The default updates.jenkins.io / get.jenkins.io redirect to
# rotating regional mirrors, which breaks builds behind restrictive egress
# proxies. The dynamic-${JENKINS_VERSION} index keeps resolved plugin versions
# compatible with the base image's Jenkins version. Scoped to this RUN so the
# running Jenkins keeps its default update site.
RUN JENKINS_UC="https://archives.jenkins.io/updates/dynamic-${JENKINS_VERSION}/update-center.json" \
    JENKINS_PLUGIN_INFO="https://archives.jenkins.io/updates/current/plugin-versions.json" \
    JENKINS_UC_DOWNLOAD_URL="https://archives.jenkins.io/plugins" \
    jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.yml
