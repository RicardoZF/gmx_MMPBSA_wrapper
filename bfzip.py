import sys, os 
import json
import os.path as osp
import zipfile

def post_process(app_out, zip_list, zipf='jobout.zip'):
    # print("zip files ......")
    file_list = []
    with zipfile.ZipFile(zipf, 'w', zipfile.ZIP_DEFLATED) as f:
        for file in zip_list:
            if os.path.exists(file):
                arcname = file.replace(f'{app_out}/', '')  if f'{app_out}/' in file else osp.basename(file)
                file_list.append(arcname)
                f.write(file, arcname=arcname)
            else:
                raise FileNotFoundError(f"outputfile: {file} not exist")
    return file_list


if __name__ == "__main__":
    app_out = sys.argv[1]
    zip_list = sys.argv[2]
    zip_list = zip_list.split(",")
    try:
        file_list = post_process(app_out, zip_list)
        result = {'result': 'success', 'file_name': 'jobout.zip', 'file_size': osp.getsize('jobout.zip'), 'file_list': file_list, 'msg': ''}
    except Exception as e:
        result = {'result': 'failed', 'file_name': '', 'file_size': 0, 'file_list': [], 'msg': str(e)}
    
    with open('result.json', 'w') as f:
        json.dump(result, f)