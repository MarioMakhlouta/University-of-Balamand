function varargout = GUI_Scientific_Calc_Group_2(varargin)
% GUI_SCIENTIFIC_CALC_GROUP_2 MATLAB code for GUI_Scientific_Calc_Group_2.fig
%      GUI_SCIENTIFIC_CALC_GROUP_2, by itself, creates a new GUI_SCIENTIFIC_CALC_GROUP_2 or raises the existing
%      singleton*.
%
%      H = GUI_SCIENTIFIC_CALC_GROUP_2 returns the handle to a new GUI_SCIENTIFIC_CALC_GROUP_2 or the handle to
%      the existing singleton*.
%
%      GUI_SCIENTIFIC_CALC_GROUP_2('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in GUI_SCIENTIFIC_CALC_GROUP_2.M with the given input arguments.
%
%      GUI_SCIENTIFIC_CALC_GROUP_2('Property','Value',...) creates a new GUI_SCIENTIFIC_CALC_GROUP_2 or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before GUI_Scientific_Calc_Group_2_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to GUI_Scientific_Calc_Group_2_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help GUI_Scientific_Calc_Group_2

% Last Modified by GUIDE v2.5 24-Jun-2012 12:33:06

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @GUI_Scientific_Calc_Group_2_OpeningFcn, ...
                   'gui_OutputFcn',  @GUI_Scientific_Calc_Group_2_OutputFcn, ...
                   'gui_LayoutFcn',  [] , ...
                   'gui_Callback',   []);
if nargin && ischar(varargin{1})
    gui_State.gui_Callback = str2func(varargin{1});
end

if nargout
    [varargout{1:nargout}] = gui_mainfcn(gui_State, varargin{:});
else
    gui_mainfcn(gui_State, varargin{:});
end
% End initialization code - DO NOT EDIT


% --- Executes just before GUI_Scientific_Calc_Group_2 is made visible.
function GUI_Scientific_Calc_Group_2_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to GUI_Scientific_Calc_Group_2 (see VARARGIN)

% Choose default command line output for GUI_Scientific_Calc_Group_2
handles.output = hObject;

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes GUI_Scientific_Calc_Group_2 wait for user response (see UIRESUME)
% uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = GUI_Scientific_Calc_Group_2_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.output;



function edit1_Callback(hObject, eventdata, handles)
% hObject    handle to edit1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit1 as text
%        str2double(get(hObject,'String')) returns contents of edit1 as a double


% --- Executes during object creation, after setting all properties.
function edit1_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


function pushbutton1_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%% This block is to read the number entered by user and enables all the operators
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'1'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton2_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to read the number entered by user and enables all the operatorsa=get(handles.edit1,'string')
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'2'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton3_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton3 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to read the number entered by user and enables all the operators
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'3'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton4_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton4 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to read the number entered by user and enables all the operators
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'4'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton5_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton5 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to read the number entered by user and enables all the operators
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'5'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton6_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton6 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to read the number entered by user and enables all the operators
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'6'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton7_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton7 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to read the number entered by user and enables all the operators
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'7'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton8_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton8 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to read the number entered by user and enables all the operators
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'8'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton9_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton9 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%%
%%This block is to read the number entered by user and enables all the operators.
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'9'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton10_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton10 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to store the already entered number in a new variable and allows user to enter the second number and also enables the digits.
a=get(handles.edit1,'string')
set(handles.edit1,'string','0')
hand_string_1=guidata(hObject);
hand_string_1.string1=str2num(a);
hand_string_1.sum=1;
guidata(hObject,hand_string_1);

set(handles.pushbutton1,'Enable','on')
set(handles.pushbutton2,'Enable','on')
set(handles.pushbutton3,'Enable','on')
set(handles.pushbutton4,'Enable','on')
set(handles.pushbutton5,'Enable','on')
set(handles.pushbutton6,'Enable','on')
set(handles.pushbutton7,'Enable','on')
set(handles.pushbutton8,'Enable','on')
set(handles.pushbutton9,'Enable','on')
set(handles.pushbutton14,'Enable','on')
set(handles.pushbutton15,'Enable','on')

function pushbutton11_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton11 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to store the already entered number in a new variable and allows user to enter the second number and also enables the digits.
a=get(handles.edit1,'string')
set(handles.edit1,'string','0')
hand_string_1=guidata(hObject);
hand_string_1.string1=str2num(a);
hand_string_1.sum=2;
guidata(hObject,hand_string_1);

set(handles.pushbutton1,'Enable','on')
set(handles.pushbutton2,'Enable','on')
set(handles.pushbutton3,'Enable','on')
set(handles.pushbutton4,'Enable','on')
set(handles.pushbutton5,'Enable','on')
set(handles.pushbutton6,'Enable','on')
set(handles.pushbutton7,'Enable','on')
set(handles.pushbutton8,'Enable','on')
set(handles.pushbutton9,'Enable','on')
set(handles.pushbutton14,'Enable','on')
set(handles.pushbutton15,'Enable','on')

function pushbutton12_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton12 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to store the already entered number in a new variable and allows user to enter the second number and also enables the digits.
a=get(handles.edit1,'string')
set(handles.edit1,'string','0')
hand_string_1=guidata(hObject);
hand_string_1.string1=str2num(a);
hand_string_1.sum=3;
guidata(hObject,hand_string_1);

set(handles.pushbutton1,'Enable','on')
set(handles.pushbutton2,'Enable','on')
set(handles.pushbutton3,'Enable','on')
set(handles.pushbutton4,'Enable','on')
set(handles.pushbutton5,'Enable','on')
set(handles.pushbutton6,'Enable','on')
set(handles.pushbutton7,'Enable','on')
set(handles.pushbutton8,'Enable','on')
set(handles.pushbutton9,'Enable','on')
set(handles.pushbutton14,'Enable','on')
set(handles.pushbutton15,'Enable','on')

function pushbutton13_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton13 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to store the already entered number in a new variable and allows user to enter the second number and also enables the digits.
a=get(handles.edit1,'string')
set(handles.edit1,'string','0')
hand_string_1=guidata(hObject);
hand_string_1.string1=str2num(a);
hand_string_1.sum=4;
guidata(hObject,hand_string_1);
set(handles.pushbutton1,'Enable','on')
set(handles.pushbutton2,'Enable','on')
set(handles.pushbutton3,'Enable','on')
set(handles.pushbutton4,'Enable','on')
set(handles.pushbutton5,'Enable','on')
set(handles.pushbutton6,'Enable','on')
set(handles.pushbutton7,'Enable','on')
set(handles.pushbutton8,'Enable','on')
set(handles.pushbutton9,'Enable','on')
set(handles.pushbutton14,'Enable','on')
set(handles.pushbutton15,'Enable','on')

function pushbutton14_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton14 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to read the decimal entered by user and enables all the operators
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'.'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton15_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton15 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to read the number entered by user and enables all the operators
a=get(handles.edit1,'string')
set(handles.edit1,'string',[a,'0'])
set(handles.pushbutton10,'Enable','on')
set(handles.pushbutton11,'Enable','on')
set(handles.pushbutton12,'Enable','on')
set(handles.pushbutton13,'Enable','on')
set(handles.pushbutton16,'Enable','on')
set(handles.pushbutton17,'Enable','on')
set(handles.pushbutton18,'Enable','on')
set(handles.pushbutton19,'Enable','on')
set(handles.pushbutton20,'Enable','on')
set(handles.pushbutton22,'Enable','on')
set(handles.pushbutton23,'Enable','on')
set(handles.pushbutton24,'Enable','on')
set(handles.pushbutton25,'Enable','on')
set(handles.pushbutton26,'Enable','on')

function pushbutton16_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton16 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%%
%%This block computes and displays the result of the arithematic operations done and disables all the digits.
a=str2num(get(handles.edit1,'string'));
hand_string_1=guidata(hObject);
b=hand_string_1.string1;
d=hand_string_1.sum;
if d==1
    sum1=a+b;
elseif d==2
    sum1=b-a;
elseif d==3
    sum1=a*b;
elseif d==4
    sum1=b/a;
elseif d==5
    sum1=b^a;
end
sum_1=num2str(sum1);
set(handles.edit1,'string',sum_1);
set(handles.pushbutton1,'Enable','off')
set(handles.pushbutton2,'Enable','off')
set(handles.pushbutton3,'Enable','off')
set(handles.pushbutton4,'Enable','off')
set(handles.pushbutton5,'Enable','off')
set(handles.pushbutton6,'Enable','off')
set(handles.pushbutton7,'Enable','off')
set(handles.pushbutton8,'Enable','off')
set(handles.pushbutton9,'Enable','off')
set(handles.pushbutton14,'Enable','off')
set(handles.pushbutton15,'Enable','off')
set(handles.pushbutton26,'Enable','on')

function pushbutton17_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton17 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to calculate Sin or Sin inverse of the entered number(in degrees) and disables all the digits.
a=str2num(get(handles.edit1,'string'));
a_1='Sin(x)';
if strcmp((get(handles.pushbutton17,'string')),a_1)
b=num2str(sind(a));
else
    b=num2str(asind(a));
end
set(handles.edit1,'string',b);

set(handles.pushbutton1,'Enable','off')
set(handles.pushbutton2,'Enable','off')
set(handles.pushbutton3,'Enable','off')
set(handles.pushbutton4,'Enable','off')
set(handles.pushbutton5,'Enable','off')
set(handles.pushbutton6,'Enable','off')
set(handles.pushbutton7,'Enable','off')
set(handles.pushbutton8,'Enable','off')
set(handles.pushbutton9,'Enable','off')
set(handles.pushbutton14,'Enable','off')
set(handles.pushbutton15,'Enable','off')
set(handles.pushbutton26,'Enable','on')


function pushbutton18_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton18 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to calculate Cos or Cos inverse of the entered number(in degrees) and disables all the digits.
a=str2num(get(handles.edit1,'string'));
a_1='Cos(x)';
if strcmp((get(handles.pushbutton17,'string')),a_1)
b=num2str(cosd(a));
else
    b=num2str(acosd(a));
end
set(handles.edit1,'string',b);

set(handles.pushbutton1,'Enable','off')
set(handles.pushbutton2,'Enable','off')
set(handles.pushbutton3,'Enable','off')
set(handles.pushbutton4,'Enable','off')
set(handles.pushbutton5,'Enable','off')
set(handles.pushbutton6,'Enable','off')
set(handles.pushbutton7,'Enable','off')
set(handles.pushbutton8,'Enable','off')
set(handles.pushbutton9,'Enable','off')
set(handles.pushbutton14,'Enable','off')
set(handles.pushbutton15,'Enable','off')
set(handles.pushbutton26,'Enable','on')



function pushbutton19_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton19 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to calculate tan or tan inverse of the entered number(in degrees) and disables all the digits.
a=str2num(get(handles.edit1,'string'));
a_1='tan(x)';
if strcmp((get(handles.pushbutton17,'string')),a_1)
b=num2str(tand(a));
else
    b=num2str(atand(a));
end
set(handles.edit1,'string',b);

set(handles.pushbutton1,'Enable','off')
set(handles.pushbutton2,'Enable','off')
set(handles.pushbutton3,'Enable','off')
set(handles.pushbutton4,'Enable','off')
set(handles.pushbutton5,'Enable','off')
set(handles.pushbutton6,'Enable','off')
set(handles.pushbutton7,'Enable','off')
set(handles.pushbutton8,'Enable','off')
set(handles.pushbutton9,'Enable','off')
set(handles.pushbutton14,'Enable','off')
set(handles.pushbutton15,'Enable','off')
set(handles.pushbutton26,'Enable','on')

function pushbutton20_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton20 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to calculate Square root of the entered number and disables all the digits.
a=str2num(get(handles.edit1,'string'));
b=num2str(sqrt(a));
set(handles.edit1,'string',b);

set(handles.pushbutton1,'Enable','off')
set(handles.pushbutton2,'Enable','off')
set(handles.pushbutton3,'Enable','off')
set(handles.pushbutton4,'Enable','off')
set(handles.pushbutton5,'Enable','off')
set(handles.pushbutton6,'Enable','off')
set(handles.pushbutton7,'Enable','off')
set(handles.pushbutton8,'Enable','off')
set(handles.pushbutton9,'Enable','off')
set(handles.pushbutton14,'Enable','off')
set(handles.pushbutton15,'Enable','off')
set(handles.pushbutton26,'Enable','on')


function pushbutton21_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton21 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%%
%%This block will reset the calc to initial state.
set(handles.edit1,'string','0');
set(handles.pushbutton1,'Enable','on');
set(handles.pushbutton2,'Enable','on');
set(handles.pushbutton3,'Enable','on');
set(handles.pushbutton4,'Enable','on');
set(handles.pushbutton5,'Enable','on');
set(handles.pushbutton6,'Enable','on');
set(handles.pushbutton7,'Enable','on');
set(handles.pushbutton8,'Enable','on');
set(handles.pushbutton9,'Enable','on');
set(handles.pushbutton14,'Enable','on');
set(handles.pushbutton15,'Enable','on');
set(handles.pushbutton10,'Enable','off');
set(handles.pushbutton11,'Enable','off');
set(handles.pushbutton12,'Enable','off');
set(handles.pushbutton13,'Enable','off');
set(handles.pushbutton17,'Enable','off');
set(handles.pushbutton18,'Enable','off');
set(handles.pushbutton19,'Enable','off');
set(handles.pushbutton20,'Enable','off');
set(handles.pushbutton22,'Enable','off');
set(handles.pushbutton23,'Enable','off');
set(handles.pushbutton24,'Enable','off');
set(handles.pushbutton16,'Enable','off');
set(handles.pushbutton25,'Enable','off');



% --- Executes on button press in pushbutton22.
function pushbutton22_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton22 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to calculate natural logarithm or exponential of the entered number and disables all the digits.
a=str2num(get(handles.edit1,'string'));
a_1='ln(x)';
if strcmp((get(handles.pushbutton17,'string')),a_1)
b=num2str(log(a));
else
    b=num2str(exp(a));
end
set(handles.edit1,'string',b);

set(handles.pushbutton1,'Enable','off')
set(handles.pushbutton2,'Enable','off')
set(handles.pushbutton3,'Enable','off')
set(handles.pushbutton4,'Enable','off')
set(handles.pushbutton5,'Enable','off')
set(handles.pushbutton6,'Enable','off')
set(handles.pushbutton7,'Enable','off')
set(handles.pushbutton8,'Enable','off')
set(handles.pushbutton9,'Enable','off')
set(handles.pushbutton14,'Enable','off')
set(handles.pushbutton15,'Enable','off')
set(handles.pushbutton26,'Enable','on')

function pushbutton23_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton23 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to calculate base 10 logarithm or 10 raised to the power of the entered number and disables all the digits.
a=str2num(get(handles.edit1,'string'));
a_1='log(x)';
if strcmp((get(handles.pushbutton17,'string')),a_1)
b=num2str(log10(a));
else
    b=num2str(10^(a));
end
set(handles.edit1,'string',b);

set(handles.pushbutton1,'Enable','off')
set(handles.pushbutton2,'Enable','off')
set(handles.pushbutton3,'Enable','off')
set(handles.pushbutton4,'Enable','off')
set(handles.pushbutton5,'Enable','off')
set(handles.pushbutton6,'Enable','off')
set(handles.pushbutton7,'Enable','off')
set(handles.pushbutton8,'Enable','off')
set(handles.pushbutton9,'Enable','off')
set(handles.pushbutton14,'Enable','off')
set(handles.pushbutton15,'Enable','off')
set(handles.pushbutton26,'Enable','on')

function pushbutton24_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton24 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to calculate factorial of the entered number and disables all the digits.
a=str2num(get(handles.edit1,'string'));
b=num2str(factorial(a));
set(handles.edit1,'string',b);

set(handles.pushbutton1,'Enable','off')
set(handles.pushbutton2,'Enable','off')
set(handles.pushbutton3,'Enable','off')
set(handles.pushbutton4,'Enable','off')
set(handles.pushbutton5,'Enable','off')
set(handles.pushbutton6,'Enable','off')
set(handles.pushbutton7,'Enable','off')
set(handles.pushbutton8,'Enable','off')
set(handles.pushbutton9,'Enable','off')
set(handles.pushbutton14,'Enable','off')
set(handles.pushbutton15,'Enable','off')
set(handles.pushbutton26,'Enable','on')


function pushbutton25_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton25 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to calculate desired power of the entered number and disables all the digits.
a=get(handles.edit1,'string')
set(handles.edit1,'string','0')
hand_string_1=guidata(hObject);
hand_string_1.string1=str2num(a);
hand_string_1.sum=5;
guidata(hObject,hand_string_1);
set(handles.pushbutton1,'Enable','on')
set(handles.pushbutton2,'Enable','on')
set(handles.pushbutton3,'Enable','on')
set(handles.pushbutton4,'Enable','on')
set(handles.pushbutton5,'Enable','on')
set(handles.pushbutton6,'Enable','on')
set(handles.pushbutton7,'Enable','on')
set(handles.pushbutton8,'Enable','on')
set(handles.pushbutton9,'Enable','on')
set(handles.pushbutton14,'Enable','on')
set(handles.pushbutton15,'Enable','on')


function pushbutton26_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton26 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

%% This block is to switch the operators Sin(x), Cos(x), tan(x), ln(x), log(x) to their respective inverses and vice versa.
if strcmp(get(handles.pushbutton17,'string'),'Sin(x)')
    set(handles.pushbutton17,'string','asin(x)');
else 
    set(handles.pushbutton17,'string','Sin(x)');
end
if strcmp(get(handles.pushbutton18,'string'),'Cos(x)')
    set(handles.pushbutton18,'string','acos(x)');
else 
    set(handles.pushbutton18,'string','Cos(x)');
end
if strcmp(get(handles.pushbutton19,'string'),'tan(x)')
    set(handles.pushbutton19,'string','atan(x)');
else 
    set(handles.pushbutton19,'string','tan(x)');
end
if strcmp(get(handles.pushbutton22,'string'),'ln(x)')
    set(handles.pushbutton22,'string','e^(x)');
else 
    set(handles.pushbutton22,'string','ln(x)');
end
if strcmp(get(handles.pushbutton23,'string'),'log(x)')
    set(handles.pushbutton23,'string','10^(x)');
else 
    set(handles.pushbutton23,'string','log(x)');
end


function pushbutton27_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton27 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
%% This block is to switch the calc on or off.
if strcmp(get(handles.pushbutton27,'string'),'On')
set(handles.pushbutton1,'Enable','on')
set(handles.pushbutton2,'Enable','on')
set(handles.pushbutton3,'Enable','on')
set(handles.pushbutton4,'Enable','on')
set(handles.pushbutton5,'Enable','on')
set(handles.pushbutton6,'Enable','on')
set(handles.pushbutton7,'Enable','on')
set(handles.pushbutton8,'Enable','on')
set(handles.pushbutton9,'Enable','on')
set(handles.pushbutton14,'Enable','on')
set(handles.pushbutton15,'Enable','on')
set(handles.pushbutton21,'Enable','on')
set(handles.edit1,'Enable','on')
set(handles.pushbutton27,'string','Off')
else
    set(handles.pushbutton1,'Enable','Off')
set(handles.pushbutton2,'Enable','off')
set(handles.pushbutton3,'Enable','off')
set(handles.pushbutton4,'Enable','off')
set(handles.pushbutton5,'Enable','off')
set(handles.pushbutton6,'Enable','off')
set(handles.pushbutton7,'Enable','off')
set(handles.pushbutton8,'Enable','off')
set(handles.pushbutton9,'Enable','off')
set(handles.pushbutton14,'Enable','off')
set(handles.pushbutton15,'Enable','off')
set(handles.pushbutton10,'Enable','off')
set(handles.pushbutton11,'Enable','off')
set(handles.pushbutton12,'Enable','off')
set(handles.pushbutton13,'Enable','off')
set(handles.pushbutton16,'Enable','off')
set(handles.pushbutton17,'Enable','off')
set(handles.pushbutton18,'Enable','off')
set(handles.pushbutton19,'Enable','off')
set(handles.pushbutton20,'Enable','off')
set(handles.pushbutton22,'Enable','off')
set(handles.pushbutton23,'Enable','off')
set(handles.pushbutton24,'Enable','off')
set(handles.pushbutton25,'Enable','off')
set(handles.pushbutton26,'Enable','off')
set(handles.pushbutton21,'Enable','off')
set(handles.edit1,'Enable','off')
set(handles.pushbutton27,'string','On')
end
    
