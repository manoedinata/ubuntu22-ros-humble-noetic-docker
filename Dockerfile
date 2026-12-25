FROM ubuntu:22.04

ARG DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-eo", "pipefail", "-c"]

RUN apt-get update && apt-get install -y locales curl software-properties-common && \
    locale-gen en_US.UTF-8 && update-locale LANG=en_US.UTF-8
ENV LANG=en_US.UTF-8

# ROS 2 Humble (official) and ROS Noetic (community PPA, prebuilt for Jammy)
RUN curl -fsSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
        -o /usr/share/keyrings/ros-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu jammy main" \
        > /etc/apt/sources.list.d/ros2.list && \
    add-apt-repository -y ppa:ros-for-jammy/noetic

RUN apt-get update && apt-get install -y \
        ros-humble-desktop-full \
        ros-dev-tools

RUN apt-get update && apt-get install -y \
        ros-noetic-desktop-full \
        ros-noetic-control-msgs \
        ros-noetic-control-toolbox \
        ros-noetic-controller-interface \
        ros-noetic-controller-manager \
        ros-noetic-controller-manager-msgs \
        ros-noetic-hardware-interface \
        ros-noetic-realtime-tools \
        ros-noetic-roslint \
        libpcap-dev \
        bash-completion build-essential cmake git vim wget

# Parallel compile jobs. ros1_bridge needs roughly 1 GB of RAM per job.
ARG JOBS=4

# Noetic packages missing from the PPA, at the same commits as
# manoedinata/ubuntu24-ros-jazzy-noetic-docker.
RUN fetch() { git init -q "$1" && git -C "$1" fetch -q --depth 1 "https://github.com/$2.git" "$3" && git -C "$1" checkout -q FETCH_HEAD; } && \
    mkdir -p /tmp/ws/src && cd /tmp/ws/src && \
    fetch four_wheel_steering_msgs ros-drivers/four_wheel_steering_msgs 1bcea815f85efbfadfac41518de5f741d2c258d4 && \
    fetch urdf_geometry_parser ros-controls/urdf_geometry_parser 1d7317a0c5ec7b808e6607a5cd6620f24e402839 && \
    fetch ros_controllers ros-controls/ros_controllers c2348e85abf35cf33cf654a84d61db206abe9a73 && \
    fetch velodyne ros-drivers/velodyne b8096297fa4eeadd5f3bb83a282fd3e21c531171 && \
    fetch /tmp/ros_canopen ros-industrial/ros_canopen 17c187a5f07bf5a487a8a0e88d0e1858551e6bee && \
    mv /tmp/ros_canopen/can_msgs . && \
    cd /tmp/ws && source /opt/ros/noetic/setup.bash && \
    catkin_make install -j"$JOBS" -DCMAKE_BUILD_TYPE=Release -DCATKIN_ENABLE_TESTING=OFF \
        -DCMAKE_INSTALL_PREFIX=/opt/ros/noetic && \
    rm -rf /tmp/ws /tmp/ros_canopen

# ros1_bridge only supports messages present in both distros at this point.
# Noetic must be sourced before Humble.
RUN git init -q /tmp/ws/src/ros1_bridge && cd /tmp/ws/src/ros1_bridge && \
    git fetch -q --depth 1 https://github.com/ros2/ros1_bridge.git 611755fd917285316051cbea80507e8b2f6b7ec1 && \
    git checkout -q FETCH_HEAD && \
    cd /tmp/ws && source /opt/ros/noetic/setup.bash && source /opt/ros/humble/setup.bash && \
    MAKEFLAGS="-j$JOBS" colcon build --merge-install --install-base /opt/ros/humble \
        --packages-select ros1_bridge --cmake-force-configure \
        --cmake-args -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF && \
    rm -rf /tmp/ws

CMD ["bash"]
