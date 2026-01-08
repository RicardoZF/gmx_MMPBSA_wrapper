FROM cloud.zelixir.com/zelixir:enterprise
SHELL ["/bin/bash", "--login", "-c"]
COPY . /user/bigfacility/Apps/gmx_MMPBSA
#RUN conda create -p /user/bigfacility/Apps/gmx_MMPBSA/envs -f /user/bigfacility/Apps/gmx_MMPBSA/gmx_MMPBSA.yml 
RUN echo -e "source /private/zdaemon/enterprise/conda/miniconda3/etc/profile.d/conda.sh\nconda activate /user/bigfacility/Apps/gmx_MMPBSA/envs/gmxmmpbsa\nexport PATH=/user/bigfacility/Apps/gmx_MMPBSA/envs/gmxmmpbsa/bin:$PATH\nsource /user/bigfacility/Apps/gmx_MMPBSA/envs/gmxmmpbsa/amber.sh\n" >> /.bashrc \
    && source /.bashrc \
    && touch /gmx_MMPBSA.log && chmod 777 /gmx_MMPBSA.log
